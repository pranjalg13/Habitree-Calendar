import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/app/controller.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/domain/snapshot_codec.dart';
import 'package:habitree/services/cloud.dart';

import '../app_helpers.dart';

const first = 'someone@example.com', second = 'other@example.com';

void main() {
  late FakeCloud cloud, otherCloud;
  late Device phone;
  late List<(String, String)> asked;
  final morning = DateTime(2026, 6, 1, 9);

  setUp(() async {
    cloud = FakeCloud();
    otherCloud = FakeCloud();
    phone = await Device.start(morning, cloud: cloud);
    phone.account.others[second] = otherCloud;
    asked = [];
  });
  tearDown(() => phone.close());

  Future<String> add(Device device, String name) => device.app.addHabit(HabitDraft(name: name));
  Set<String> names() => {for (final h in phone.app.activeHabits) h.name};

  AskToCopy answer(bool yes) => (from, to) async {
    asked.add((from, to));
    return yes;
  };

  /// One habit, synced with the first account, then signed out. The next sign-in is with
  /// the second account.
  Future<void> switchAccount() async {
    await add(phone, 'a');
    await phone.app.signIn();
    await phone.app.signOut();
    phone.account.email = second;
  }

  group('signing in with another account', () {
    setUp(switchAccount);

    test('asks, and copies after a yes', () async {
      expect(await phone.app.signIn(askToCopy: answer(true)), SignInResult.done);
      expect(asked, [(first, second)]);
      expect(decodeSnapshot(otherCloud.backup!).habits.single.name, 'a');
      expect(phone.app.settings.account, second);
      expect(phone.app.settings.lastAccount, second);
    });

    test('a no uploads nothing and keeps the tree', () async {
      expect(await phone.app.signIn(askToCopy: answer(false)), SignInResult.cancelled);
      await phone.app.sync();
      expect(asked.length, 1);
      expect(otherCloud.writes, 0);
      expect(names(), {'a'});
      expect(phone.app.syncState, SyncState.off);
      expect(phone.account.current, isNull);
      expect(phone.app.settings.lastAccount, first);
    });

    test('with nobody to ask, the answer is no', () async {
      expect(await phone.app.signIn(), SignInResult.cancelled);
      expect(otherCloud.writes, 0);
      expect(phone.account.current, isNull);
    });

    test('asks when the backup there is the same tree', () async {
      otherCloud.backup = cloud.backup;
      await add(phone, 'b');
      expect(await phone.app.signIn(askToCopy: answer(false)), SignInResult.cancelled);
      expect(asked.length, 1);
      expect(decodeSnapshot(otherCloud.backup!).habits.length, 1);
    });

    test('leaves a different tree there to the usual choice', () async {
      final tablet = await Device.start(morning, cloud: otherCloud);
      await add(tablet, 'b');
      await tablet.app.signIn();
      await tablet.close();
      final before = otherCloud.backup;
      expect(await phone.app.signIn(askToCopy: answer(false)), SignInResult.done);
      expect(asked, isEmpty);
      expect(phone.app.cloudConflict, isNotNull);
      expect(otherCloud.backup, before);
      // Nothing was synced yet, so the habits still belong with the first account.
      expect(phone.app.settings.lastAccount, first);
      await phone.app.resolveCloud(KeepChoice.phone);
      expect(phone.app.settings.lastAccount, second);
    });

    test('fails without uploading when the backup there cannot be read', () async {
      otherCloud.failRead = Exception('offline');
      expect(await phone.app.signIn(askToCopy: answer(true)), SignInResult.failed);
      expect(asked, isEmpty);
      expect(otherCloud.writes, 0);
      expect(phone.app.syncState, SyncState.off);
      expect(phone.account.current, isNull);
    });

    test('asks after a restart too', () async {
      await phone.reopen();
      await phone.app.signIn(askToCopy: answer(false));
      expect(asked, [(first, second)]);
      expect(otherCloud.writes, 0);
    });

    test('says nothing when it is the same account again', () async {
      phone.account.email = first;
      expect(await phone.app.signIn(askToCopy: answer(false)), SignInResult.done);
      expect(asked, isEmpty);
      expect(phone.app.syncState, SyncState.idle);
    });

    test('says nothing when the phone has no habits', () async {
      await phone.app.delete(phone.app.activeHabits.single.id);
      expect(await phone.app.signIn(askToCopy: answer(false)), SignInResult.done);
      expect(asked, isEmpty);
    });
  });

  test('settings from an older version count their account as the last one', () {
    expect(Settings.fromMap({'account': first}).lastAccount, first);
    expect(Settings.fromMap({'account': second, 'lastAccount': first}).lastAccount, first);
    expect(Settings.fromMap({}).lastAccount, isNull);
  });

  test('an upload that broke off still counts as synced', () async {
    await add(phone, 'a');
    cloud.failWrite = Exception('offline');
    await phone.app.signIn();
    expect(phone.app.settings.lastAccount, first);
  });

  test('refusing after access ended also ends the older sign-in', () async {
    await add(phone, 'a');
    await phone.app.signIn();
    cloud.failRead = const CloudAccessEnded();
    await phone.app.sync();
    phone.account.email = second;
    expect(await phone.app.signIn(askToCopy: answer(false)), SignInResult.cancelled);
    // Otherwise the next sync could upload to the second account.
    expect(phone.app.syncState, SyncState.off);
    await phone.app.resume();
    await add(phone, 'b');
    await phone.app.sync();
    expect(otherCloud.writes, 0);
  });

  test(
    'closed during the question, it does not sync to the new account at the next start',
    () async {
      await add(phone, 'a');
      await phone.app.signIn();
      // The backup stopped, someone else signed in, and then the app was closed.
      phone.account.current = second;
      await phone.reopen();
      await add(phone, 'b');
      await phone.app.sync();
      expect(otherCloud.writes, 0);
      expect(phone.app.syncState, SyncState.ended);
      expect(names(), {'a', 'b'});
    },
  );

  group('while the account changes', () {
    test('a running sync ends before the sheet opens', () async {
      await add(phone, 'a');
      await phone.app.signIn();
      final reading = Completer<void>();
      cloud.duringRead = () => reading.future;
      final running = phone.app.sync();
      phone.account.log.clear();
      final signIn = phone.app.signIn();
      await pumpEventQueue();
      expect(phone.account.log, isEmpty);
      cloud.duringRead = null;
      reading.complete();
      await running;
      await signIn;
      expect(phone.account.log, ['sign in']);
    });

    test('nothing syncs until it has settled', () async {
      await add(phone, 'a');
      await phone.app.signIn();
      final writes = cloud.writes;
      phone.account.email = null; // The person closes the sheet.
      phone.account.duringSignIn = () async {
        await add(phone, 'b'); // Starts the timer.
        await phone.app.resume();
        await phone.app.sync();
        await pumpEventQueue();
        expect(phone.app.syncState, SyncState.idle);
        expect(cloud.writes, writes);
      };
      expect(await phone.app.signIn(), SignInResult.cancelled);
      await phone.app.sync();
      expect(decodeSnapshot(cloud.backup!).habits.length, 2);
    });
  });

  group('deleting the backup', () {
    setUp(() async {
      await add(phone, 'a');
      await phone.app.signIn();
      phone.account.log.clear();
    });

    test('empties the cloud, ends access, signs out and keeps the tree', () async {
      expect(await phone.app.deleteBackup(), DeleteBackupResult.done);
      expect(cloud.backup, isNull);
      expect(phone.account.log, ['delete user', 'sign out']);
      expect(phone.app.syncState, SyncState.off);
      expect(names(), {'a'});
      await add(phone, 'b');
      await phone.app.resume();
      await pumpEventQueue();
      expect(cloud.backup, isNull);
    });

    test('waits for a running sync, so that it cannot bring the backup back', () async {
      final reading = Completer<void>();
      cloud.duringRead = () => reading.future;
      unawaited(phone.app.sync());
      final deleting = phone.app.deleteBackup();
      await pumpEventQueue();
      expect(cloud.backup, isNotNull);
      reading.complete();
      expect(await deleting, DeleteBackupResult.done);
      expect(cloud.backup, isNull);
    });

    test('nothing is deleted unless the account is picked once more', () async {
      phone.account.confirmed = false;
      expect(await phone.app.deleteBackup(), DeleteBackupResult.cancelled);
      expect(cloud.backup, isNotNull);
      expect(phone.account.log, isEmpty);
      expect(phone.app.settings.account, first);
    });

    test('a failure keeps the person signed in', () async {
      cloud.failDelete = Exception('offline');
      expect(await phone.app.deleteBackup(), DeleteBackupResult.failed);
      expect(phone.account.log, isEmpty);
      expect(phone.app.settings.account, first);
      expect(phone.app.syncState, SyncState.idle);
      cloud.failDelete = const CloudAccessEnded();
      expect(await phone.app.deleteBackup(), DeleteBackupResult.failed);
      expect(phone.app.syncState, SyncState.ended);
    });

    test('signs out even if access could not be ended, and says so', () async {
      phone.account.failDeleteUser = Exception('offline');
      expect(await phone.app.deleteBackup(), DeleteBackupResult.userLeft);
      expect(cloud.backup, isNull);
      expect(phone.account.log, ['delete user', 'sign out']);
      expect(phone.app.syncState, SyncState.off);
    });
  });

  test('ended access is told apart from other failures, and signing in again helps', () async {
    await add(phone, 'a');
    await phone.app.signIn();
    cloud.failRead = Exception('offline');
    await phone.app.sync();
    expect(phone.app.syncState, SyncState.failed);
    cloud.failRead = const CloudAccessEnded();
    await phone.app.sync();
    expect(phone.app.syncState, SyncState.ended);
    expect(names(), {'a'});
    cloud.failRead = null;
    expect(await phone.app.signIn(), SignInResult.done);
    expect(phone.app.syncState, SyncState.idle);
  });
}
