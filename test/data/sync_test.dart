import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/app/controller.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/domain/snapshot_codec.dart';
import 'package:habitree/services/cloud.dart';

import '../app_helpers.dart';

void main() {
  late FakeCloud cloud;
  late Device phone, tablet;
  final morning = DateTime(2026, 6, 1, 9);

  setUp(() async {
    cloud = FakeCloud();
    phone = await Device.start(morning, cloud: cloud);
    tablet = await Device.start(morning, cloud: cloud);
  });
  tearDown(() async {
    await phone.close();
    await tablet.close();
  });

  Future<String> add(Device device, String name) => device.app.addHabit(HabitDraft(name: name));
  Set<String> names(Device device) => {for (final h in device.app.activeHabits) h.name};

  test('first sign-in uploads what is on the phone', () async {
    await add(phone, 'a');
    expect(await phone.app.signIn(), SignInResult.done);
    expect(decodeSnapshot(cloud.backup!).habits.single.name, 'a');
    expect(phone.app.settings.lastSynced, isNotNull);
    expect(phone.app.syncState, SyncState.idle);
  });

  test('a new device takes the cloud copy without a question', () async {
    await add(phone, 'a');
    await phone.app.signIn();
    await tablet.app.signIn();
    expect(names(tablet), {'a'});
    expect(tablet.app.cloudConflict, isNull);
    expect(tablet.app.data.treeId, phone.app.data.treeId);
  });

  test('an empty cloud copy never wipes a phone that has habits', () async {
    await phone.app.signIn();
    await add(tablet, 'b');
    await tablet.app.signIn();
    expect(names(tablet), {'b'});
    expect(decodeSnapshot(cloud.backup!).habits.single.name, 'b');
  });

  test('ticks made offline on both devices all survive', () async {
    final a = await add(phone, 'a');
    final b = await add(phone, 'b');
    await phone.app.signIn();
    await tablet.app.signIn();
    cloud
      ..failRead = Exception('offline')
      ..failWrite = Exception('offline');
    await phone.tick(a);
    await tablet.tick(b);
    await phone.app.sync();
    expect(phone.app.syncState, SyncState.failed);
    expect(phone.app.ledger.todayRecord.done, {a});
    cloud
      ..failRead = null
      ..failWrite = null;
    await phone.app.sync();
    await tablet.app.sync();
    await phone.app.sync();
    expect(phone.app.ledger.points, 1);
    expect(tablet.app.ledger.points, 1);
    expect(phone.app.syncState, SyncState.idle);
  });

  test('a write lost to a race is repaired by the next sync', () async {
    final a = await add(phone, 'a');
    final b = await add(phone, 'b');
    await phone.app.signIn();
    await tablet.app.signIn();
    final before = cloud.backup;
    await phone.tick(a);
    await phone.app.sync();
    cloud.backup = before; // Another device overwrote it from an older read.
    await tablet.tick(b);
    await tablet.app.sync();
    await phone.app.sync();
    await tablet.app.sync();
    expect((phone.app.ledger.points, tablet.app.ledger.points), (1, 1));
  });

  test('a tick made while a sync is downloading is kept', () async {
    final a = await add(phone, 'a');
    await phone.app.signIn();
    await tablet.app.signIn();
    await add(tablet, 'b');
    await tablet.app.sync();
    cloud.duringRead = () async {
      cloud.duringRead = null;
      await phone.tick(a);
    };
    await phone.app.sync();
    expect(phone.app.ledger.todayRecord.done, {a});
    expect(names(phone), {'a', 'b'});
    expect((await phone.store.load()).completions.single.done, isTrue);
  });

  test('when another phone syncs in between, its changes are taken in too', () async {
    await add(phone, 'a');
    await phone.app.signIn();
    await tablet.app.signIn();
    await add(phone, 'b');
    await add(tablet, 'c');
    cloud.duringRead = () async {
      cloud.duringRead = null;
      await tablet.app.sync();
    };
    await phone.app.sync();
    expect(phone.app.syncState, SyncState.idle);
    expect({for (final h in decodeSnapshot(cloud.backup!).habits) h.name}, {'a', 'b', 'c'});
    expect(names(phone), {'a', 'b', 'c'});
  });

  test('it gives up after a few such tries, and nothing is lost', () async {
    await add(phone, 'a');
    await phone.app.signIn();
    await add(phone, 'b');
    cloud.failWrite = const CloudChanged();
    await phone.app.sync();
    expect(phone.app.syncState, SyncState.failed);
    expect(names(phone), {'a', 'b'});
  });

  test('nothing new means nothing is uploaded', () async {
    await add(phone, 'a');
    await phone.app.signIn();
    final writes = cloud.writes;
    await phone.app.sync();
    await phone.app.resume();
    await phone.app.sync();
    expect(cloud.writes, writes);
  });

  for (final (name, bad) in [
    ('damaged', '{"format":"habitree"'),
    ('newer', '{"format":"habitree","version":99}'),
  ]) {
    test('a $name cloud file is never overwritten', () async {
      await add(phone, 'a');
      cloud.backup = bad;
      await phone.app.signIn();
      expect(phone.app.syncState, SyncState.failed);
      expect(cloud.backup, bad);
      expect(names(phone), {'a'});
    });
  }

  group('two different trees', () {
    late String cloudBefore;
    setUp(() async {
      final a = await add(phone, 'phone habit');
      await phone.tick(a);
      await add(tablet, 'tablet habit');
      await tablet.app.signIn();
      cloudBefore = cloud.backup!;
      await phone.app.signIn();
    });

    test('nothing changes until the person chooses', () async {
      expect(phone.app.cloudConflict, isNotNull);
      await phone.app.sync();
      await add(phone, 'more');
      await phone.app.sync();
      expect(cloud.backup, cloudBefore);
      expect(names(phone), {'phone habit', 'more'});
    });

    test('combine keeps both, and the other device follows quietly', () async {
      final promised = phone.app.combinedPoints(phone.app.cloudConflict!);
      await phone.app.resolveCloud(KeepChoice.combine);
      expect(names(phone), {'phone habit', 'tablet habit'});
      expect(phone.app.ledger.points, promised);
      expect((await phone.app.copies.list()).length, 2);
      await tablet.app.sync();
      expect(tablet.app.cloudConflict, isNull);
      expect(names(tablet), {'phone habit', 'tablet habit'});
    });

    test('use the backup replaces this phone only', () async {
      await phone.app.resolveCloud(KeepChoice.backup);
      expect(names(phone), {'tablet habit'});
      expect(cloud.backup, cloudBefore);
      expect((await phone.app.copies.list()).length, 2);
    });

    test('use this phone replaces the cloud, and the other device is asked', () async {
      await phone.app.resolveCloud(KeepChoice.phone);
      expect(decodeSnapshot(cloud.backup!).habits.single.name, 'phone habit');
      expect(names(phone), {'phone habit'});
      await tablet.app.sync();
      expect(tablet.app.cloudConflict, isNotNull);
      expect(names(tablet), {'tablet habit'});
    });

    test('a failed upload leaves the question open', () async {
      cloud.failWrite = Exception('offline');
      await expectLater(phone.app.resolveCloud(KeepChoice.phone), throwsException);
      expect(phone.app.cloudConflict, isNotNull);
      expect(names(phone), {'phone habit'});
    });

    test('signing out drops the question and keeps the tree', () async {
      await phone.app.signOut();
      expect(phone.app.cloudConflict, isNull);
      expect(phone.app.syncState, SyncState.off);
      expect(names(phone), {'phone habit'});
      expect(cloud.backup, cloudBefore);
    });
  });

  test('restoring an old backup does not quietly rewind other devices', () async {
    await add(phone, 'a');
    final old = decodeSnapshot(phone.app.exportText());
    await add(phone, 'b');
    await phone.app.signIn();
    await tablet.app.signIn();
    await phone.app.importBackup(old, KeepChoice.backup);
    await phone.app.sync();
    expect(phone.app.cloudConflict, isNotNull);
    expect(names(tablet), {'a', 'b'});
  });

  test('cancelled, failed and unavailable sign-ins change nothing', () async {
    await add(phone, 'a');
    phone.account.email = null;
    expect(await phone.app.signIn(), SignInResult.cancelled);
    phone.account.failSignIn = Exception('x');
    expect(await phone.app.signIn(), SignInResult.failed);
    phone.account.isAvailable = false;
    expect(await phone.app.signIn(), SignInResult.notSetUp);
    expect(phone.app.syncState, SyncState.off);
    expect(cloud.backup, isNull);
  });

  test('a fast clock on one device cannot block edits on the other', () async {
    final a = await add(phone, 'a');
    await phone.app.signIn();
    await tablet.app.signIn();
    tablet.now = morning.add(const Duration(hours: 5));
    await tablet.tick(a);
    await tablet.app.sync();
    await phone.app.sync();
    expect(phone.app.ledger.points, 1);
    await phone.tick(a);
    await phone.app.sync();
    await tablet.app.sync();
    expect((phone.app.ledger.points, tablet.app.ledger.points), (0, 0));
  });

  test('records from the cloud keep the same meaning after a restart', () async {
    await add(phone, 'a');
    await phone.app.signIn();
    await tablet.app.signIn();
    final stored = await tablet.store.load();
    expect(stored.treeId, phone.app.data.treeId);
    expect(stored.schedules.single.weekdays, ScheduleVersion.everyDay);
  });
}
