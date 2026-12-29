import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/app/controller.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/data/store.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/ledger.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/domain/snapshot_codec.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../app_helpers.dart';

void main() {
  late Device phone;
  DateTime at(int month, int day, [int hour = 9, int minute = 0]) =>
      DateTime(2026, month, day, hour, minute);

  setUp(() async => phone = await Device.start(at(6, 1)));
  tearDown(() => phone.close());

  Future<String> add(String name, {int days = ScheduleVersion.everyDay}) =>
      phone.app.addHabit(HabitDraft(name: name, weekdays: days));

  test('a new phone is empty and has not met the person yet', () {
    expect(phone.app.data.isEmpty, isTrue);
    expect(phone.app.settings.onboarded, isFalse);
    expect(phone.app.welcome, isNull);
    expect(phone.app.syncState, SyncState.off);
  });

  test('everything survives closing and opening the app', () async {
    final id = await phone.app.addHabit(
      const HabitDraft(
        name: '  सुबह की सैर ',
        note: 'x',
        kind: HabitKind.avoid,
        icon: 'walk',
        color: 0xFFB4511B,
        weekdays: 5,
        reminderMinutes: 420,
      ),
    );
    await phone.tick(id);
    await phone.app.updateSettings((s) => s.copyWith(language: AppLanguage.hi, onboarded: true));
    final again = await Store.open(databaseFactoryFfiNoIsolate, phone.path);
    final data = await again.load();
    expect(encodeSnapshot(data), encodeSnapshot(phone.app.data));
    expect(data.habits.single.name, 'सुबह की सैर');
    final settings = await again.loadSettings();
    expect((settings.language, settings.onboarded), (AppLanguage.hi, true));
  });

  test('ticking and unticking moves the point both ways', () async {
    final id = await add('a');
    await phone.tick(id);
    expect(phone.app.ledger.points, 1);
    await phone.tick(id);
    expect(phone.app.ledger.points, 0);
    await phone.tick(id);
    expect(phone.app.ledger.points, 1);
  });

  test('fast double taps end where the last tap says', () async {
    final id = await add('a');
    await Future.wait([phone.tick(id), phone.tick(id), phone.tick(id)]);
    expect(phone.app.ledger.points, 1);
    expect((await phone.store.load()).completions.single.done, isTrue);
  });

  test('a tap that lands after midnight changes nothing but the date', () async {
    final id = await add('a');
    final shown = phone.app.today;
    phone.now = at(6, 2, 0, 1);
    await phone.app.toggle(id, shownDay: shown);
    expect(phone.app.today, Day.ymd(2026, 6, 2));
    expect(phone.app.data.completions, isEmpty);
  });

  test('a habit that is not due today cannot be ticked', () async {
    final id = await add('a', days: 2); // Tuesdays; today is a Monday.
    await phone.tick(id);
    expect(phone.app.data.completions, isEmpty);
  });

  test('flying west to yesterday\'s date loses nothing', () async {
    final id = await add('a');
    await phone.tick(id);
    await phone.goTo(at(6, 2));
    await phone.tick(id);
    expect(phone.app.ledger.points, 2);
    await phone.goTo(at(6, 1, 23));
    expect(phone.app.ledger.points, 1);
    expect(phone.app.welcome, isNull);
    await phone.goTo(at(6, 2));
    expect(phone.app.ledger.points, 2);
  });

  group('welcome back', () {
    test('stays away after a complete day or a rest day', () async {
      final id = await add('a', days: 1 | 4);
      await phone.tick(id);
      await phone.goTo(at(6, 2));
      expect(phone.app.welcome, isNull);
      await phone.goTo(at(6, 3));
      expect(phone.app.welcome, isNull);
    });

    test('appears once after a missed day', () async {
      final id = await add('a');
      await phone.tick(id);
      await phone.goTo(at(6, 2));
      await phone.goTo(at(6, 3));
      final w = phone.app.welcome!;
      expect((w.missedDays, w.leavesFallen, w.shieldsUsed), (1, 1, 0));
      expect(w.last.status, DayStatus.missed);
      phone.app.dismissWelcome();
      await phone.goTo(at(6, 3, 18));
      expect(phone.app.welcome, isNull);
    });

    test('sums up a long absence, and never counts leaves that were not there', () async {
      final id = await add('a');
      await phone.tick(id);
      await phone.goTo(at(6, 2));
      await phone.tick(id);
      await phone.goTo(at(6, 12));
      final w = phone.app.welcome!;
      expect((w.missedDays, w.leavesFallen), (9, 2));
      expect(phone.app.ledger.points, 0);
    });

    test('mentions shields that were used', () async {
      final id = await add('a');
      for (var day = 1; day <= 30; day++) {
        await phone.goTo(at(6, day));
        await phone.tick(id);
      }
      await phone.goTo(at(7, 1));
      expect(phone.app.ledger.shields, 1);
      await phone.goTo(at(7, 2));
      final w = phone.app.welcome!;
      expect((w.leavesFallen, w.shieldsUsed), (0, 1));
      expect(phone.app.ledger.streak, 30);
    });
  });

  group('managing habits', () {
    test('refuses an empty name or no days', () {
      expect(() => add('   '), throwsArgumentError);
      expect(() => add('a', days: 0), throwsArgumentError);
      expect(phone.app.data.habits, isEmpty);
    });

    test('changing the days keeps the past, and an unrelated edit adds no version', () async {
      final id = await add('a');
      await phone.tick(id);
      await phone.goTo(at(6, 2));
      await phone.app.editHabit(id, const HabitDraft(name: 'renamed'));
      expect(phone.app.data.schedules.length, 1);
      await phone.app.editHabit(id, const HabitDraft(name: 'renamed', weekdays: 1));
      expect(phone.app.data.schedules.length, 2);
      expect(phone.app.ledger.todayRecord.status, DayStatus.rest);
      expect(phone.app.ledger.points, 1);
      expect(phone.app.habit(id)!.name, 'renamed');
    });

    test('a reminder can be removed', () async {
      final id = await phone.app.addHabit(const HabitDraft(name: 'a', reminderMinutes: 0));
      expect(phone.app.habit(id)!.reminderMinutes, 0);
      await phone.app.editHabit(id, const HabitDraft(name: 'a'));
      expect(phone.app.habit(id)!.reminderMinutes, isNull);
    });

    test('archive, then restore with the same days', () async {
      final id = await add('a', days: 31);
      await phone.app.archive(id);
      expect(phone.app.activeHabits, isEmpty);
      expect(phone.app.archivedHabits.single.id, id);
      await phone.app.restore(id);
      expect(phone.app.plan.versionOn(id, phone.app.today)!.weekdays, 31);
      expect(phone.app.activeHabits.single.id, id);
    });

    test('delete recounts and stays deleted after a restart', () async {
      final a = await add('a');
      final b = await add('b');
      await phone.tick(a);
      expect(phone.app.ledger.points, 0);
      await phone.app.delete(b);
      expect(phone.app.ledger.points, 1);
      expect((await phone.store.load()).habits.singleWhere((h) => h.id == b).deleted, isTrue);
    });
  });

  test('a failed save shows what is really stored', () async {
    final id = await add('a');
    await phone.store.close();
    await expectLater(phone.tick(id), throwsA(anything));
    expect(phone.app.ledger.points, 0);
    // tearDown closes the store again, which must be harmless.
  });

  test('a tick made by the widget is picked up on return', () async {
    final id = await add('a');
    await phone.store.save(
      Changes(
        completions: [
          Completion(
            habitId: id,
            day: phone.app.today,
            done: true,
            updatedAt: at(6, 1, 10).millisecondsSinceEpoch,
          ),
        ],
      ),
    );
    await phone.goTo(at(6, 1, 11));
    expect(phone.app.ledger.points, 1);
  });

  test('the database keeps the newer of two versions', () async {
    final id = await add('a');
    Completion c(bool done, int time) =>
        Completion(habitId: id, day: phone.app.today, done: done, updatedAt: time);
    await phone.store.save(Changes(completions: [c(true, 200)]));
    await phone.store.save(Changes(completions: [c(false, 100)]));
    expect((await phone.store.load()).completions.single.done, isTrue);
  });

  group('import', () {
    Future<Snapshot> other() async {
      final old = await Device.start(at(3, 1));
      final id = await old.app.addHabit(const HabitDraft(name: 'old'));
      for (var day = 1; day <= 5; day++) {
        await old.goTo(at(3, day));
        await old.tick(id);
      }
      await old.app.archive(id);
      final copy = decodeSnapshot(old.app.exportText());
      await old.close();
      return copy;
    }

    test('an empty phone takes a backup without asking', () async {
      final backup = await other();
      expect(phone.app.needsChoice(backup), isFalse);
      await phone.app.importBackup(backup, KeepChoice.backup);
      expect(phone.app.habit(backup.habits.single.id)!.name, 'old');
    });

    test('each choice does what it says, and saves both trees first', () async {
      final backup = await other();
      final id = await add('new');
      await phone.tick(id);
      expect(phone.app.needsChoice(backup), isTrue);

      await phone.app.importBackup(backup, KeepChoice.phone);
      expect(phone.app.activeHabits.single.name, 'new');
      expect(await phone.app.copies.list(), isEmpty);

      final promised = phone.app.combinedPoints(backup);
      await phone.app.importBackup(backup, KeepChoice.combine);
      expect(phone.app.data.habits.length, 2);
      expect(phone.app.ledger.points, promised);
      expect((await phone.app.copies.list()).length, 2);

      await phone.app.importBackup(backup, KeepChoice.backup);
      expect(phone.app.data.habits.single.name, 'old');
      final copies = await phone.app.copies.list();
      final phoneCopy = copies.firstWhere((f) => f.path.endsWith('-phone.json'));
      expect(decodeSnapshot(await phoneCopy.readAsString()).habits.length, 2);
    });
  });
}
