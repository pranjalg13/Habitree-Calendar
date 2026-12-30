import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/domain/snapshot_codec.dart';
import 'package:habitree/ui/app.dart';
import 'package:habitree/ui/screens/habits.dart';
import 'package:habitree/ui/screens/import.dart';
import 'package:habitree/ui/widgets/habit_fields.dart';
import 'package:material_ui/material_ui.dart';

import '../app_helpers.dart';
import 'ui_helpers.dart';

const fresh = Settings(language: AppLanguage.en);

/// One habit called Stretch, done every day from [from] for [days] days.
Snapshot other({String tree = 'other', int days = 10}) {
  final from = Day.ymd(2026, 1, 1);
  return Snapshot(
    treeId: tree,
    habits: const [Habit(id: 'x', name: 'Stretch', updatedAt: 1)],
    schedules: [
      ScheduleVersion(habitId: 'x', from: from, weekdays: 127, updatedAt: 1),
      ScheduleVersion(
        habitId: 'x',
        from: from.plus(days),
        weekdays: 127,
        active: false,
        updatedAt: 1,
      ),
    ],
    completions: [
      for (var i = 0; i < days; i++)
        Completion(habitId: 'x', day: from.plus(i), done: true, updatedAt: 1),
    ],
  );
}

void main() {
  setUpAll(loadFonts);

  group('Getting started', () {
    testWidgets('from the first screen to a planted seed', (t) async {
      final phone = await launch(t, settings: fresh);
      await tapOn(t, find.text('Plant my seed'));
      await tapOn(t, find.text('Next'));
      // No name yet, so it stays and says why.
      await tapOn(t, find.text('Next'));
      expect(find.text('Give your habit a name'), findsOneWidget);
      await tapOn(t, find.text('No sugar in tea'));
      await tapOn(t, find.text('Next'));
      expect(find.text('May we remind you at 07:00?'), findsOneWidget);
      await tapOn(t, find.text('Allow reminders'));
      expect(phone.reminders.asked, 1);
      await tapOn(t, find.text('Keep it on this phone'));
      expect(find.text('0 of 1 habits completed'), findsOneWidget);
      final habit = phone.device.app.activeHabits.single;
      expect(
        (habit.name, habit.kind, habit.reminderMinutes),
        ('No sugar in tea', HabitKind.avoid, 420),
      );
      await t.runAsync(phone.device.reopen);
      expect(phone.device.app.settings.onboarded, isTrue);
      expect(phone.device.app.activeHabits.length, 1);
    });

    testWidgets('saying not now saves no reminder', (t) async {
      final phone = await launch(t, settings: fresh);
      await tapOn(t, find.text('Plant my seed'));
      await tapOn(t, find.text('Next'));
      await t.enterText(find.byType(TextField), '  Stretch  ');
      await tapOn(t, find.text('Next'));
      await tapOn(t, find.text('Not now'));
      expect(phone.reminders.asked, 0);
      await tapOn(t, find.text('Keep it on this phone'));
      final habit = phone.device.app.activeHabits.single;
      expect((habit.name, habit.reminderMinutes), ('Stretch', null));
    });

    /// As on Android 14 and later, where exact times are off until allowed.
    Future<Phone> toReminders(WidgetTester t) async {
      final phone = await launch(t, settings: fresh);
      phone.reminders.isOnTime = false;
      await tapOn(t, find.text('Plant my seed'));
      await tapOn(t, find.text('Next'));
      await tapOn(t, find.text('Meditate'));
      await tapOn(t, find.text('Next'));
      return phone;
    }

    const onTimeQuestion = 'Should reminders come right at 07:00?';

    testWidgets('asks for exact times once reminders are allowed', (t) async {
      final phone = await toReminders(t);
      await tapOn(t, find.text('Allow reminders'));
      expect(find.text(onTimeQuestion), findsOneWidget);
      await tapOn(t, find.text('Allow exact times'));
      expect(phone.reminders.askedOnTime, 1);
      expect(find.textContaining('up to an hour late'), findsNothing);
      await tapOn(t, find.text('Keep it on this phone'));
      expect(phone.device.app.activeHabits.single.reminderMinutes, 420);
    });

    testWidgets('refusing exact times keeps the reminder, and Settings asks again', (t) async {
      final phone = await toReminders(t);
      phone.reminders.grantsOnTime = false;
      await tapOn(t, find.text('Allow reminders'));
      await tapOn(t, find.text('Allow exact times'));
      expect(find.textContaining('You can change this in Settings'), findsOneWidget);
      await tapOn(t, find.text('Keep it on this phone'));
      expect(phone.device.app.activeHabits.single.reminderMinutes, 420);
      phone.reminders.grantsOnTime = true;
      await tapOn(t, find.text('Settings'));
      await tapOn(t, find.text('Fix'));
      expect(phone.reminders.askedOnTime, 2);
      expect(find.text('Fix'), findsNothing);
    });

    testWidgets('exact times can be skipped, and back returns to reminders', (t) async {
      final phone = await toReminders(t);
      await tapOn(t, find.text('Allow reminders'));
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.text('May we remind you at 07:00?'), findsOneWidget);
      await tapOn(t, find.text('Allow reminders'));
      await tapOn(t, find.text('Not now'));
      expect(phone.reminders.askedOnTime, 0);
      await tapOn(t, find.text('Keep it on this phone'));
      expect(phone.device.app.activeHabits.single.reminderMinutes, 420);
    });

    testWidgets('does not ask for exact times when reminders are refused', (t) async {
      final phone = await toReminders(t);
      phone.reminders.grants = false;
      await tapOn(t, find.text('Allow reminders'));
      expect(find.text(onTimeQuestion), findsNothing);
      expect(find.text('Keep it on this phone'), findsOneWidget);
    });

    testWidgets('going back keeps what was typed and saves nothing', (t) async {
      final phone = await launch(t, settings: fresh);
      await tapOn(t, find.text('Plant my seed'));
      await tapOn(t, find.text('Next'));
      await t.enterText(find.byType(TextField), 'Stretch');
      await tapOn(t, find.text('Next'));
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.text('Stretch'), findsOneWidget);
      expect(phone.device.app.data.isEmpty, isTrue);
    });

    testWidgets('needs at least one day', (t) async {
      await launch(t, settings: fresh);
      await tapOn(t, find.text('Plant my seed'));
      await tapOn(t, find.text('Next'));
      await tapOn(t, find.text('Meditate'));
      for (final day in [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ]) {
        await tapOn(t, find.bySemanticsLabel(day));
      }
      await tapOn(t, find.text('Next'));
      expect(find.text('Pick at least one day'), findsOneWidget);
      expect(find.text('What will you start with?'), findsOneWidget);
    });

    testWidgets('Hindi applies at once and is kept', (t) async {
      final phone = await launch(t, settings: fresh);
      await tapOn(t, find.text('हिन्दी'));
      expect(find.text('मेरा बीज लगाएँ'), findsOneWidget);
      expect(phone.device.app.settings.language, AppLanguage.hi);
    });

    testWidgets('a build without Google set up says so and still starts', (t) async {
      final phone = await launch(t, settings: fresh);
      phone.device.account.isAvailable = false;
      await tapOn(t, find.text('Plant my seed'));
      await tapOn(t, find.text('Next'));
      await tapOn(t, find.text('Meditate'));
      await tapOn(t, find.text('Next'));
      await tapOn(t, find.text('Not now'));
      await tapOn(t, find.text('Continue with Google'));
      expect(find.text('Google sign-in is not set up in this version of the app.'), findsOneWidget);
      expect(find.text('0 of 1 habits completed'), findsOneWidget);
    });

    testWidgets('restoring a file skips the rest', (t) async {
      final phone = await launch(t, settings: fresh);
      phone.files.toPick = encodeSnapshot(sampleData());
      await tapOn(t, find.text('Restore a backup'));
      await tapOn(t, find.text('Choose a file'));
      expect(find.text('3 of 5 habits completed'), findsOneWidget);
      expect(phone.device.app.settings.onboarded, isTrue);
    });

    testWidgets('restoring from an empty Google account stays put', (t) async {
      final phone = await launch(t, settings: fresh);
      await tapOn(t, find.text('Restore a backup'));
      await tapOn(t, find.text('Continue with Google'));
      expect(find.textContaining('no Habitree backup in that account'), findsOneWidget);
      expect(phone.device.app.settings.onboarded, isFalse);
    });

    testWidgets('restoring from Google brings the tree back', (t) async {
      final cloud = FakeCloud()..backup = encodeSnapshot(sampleData());
      await launch(t, settings: fresh, cloud: cloud);
      await tapOn(t, find.text('Restore a backup'));
      await tapOn(t, find.text('Continue with Google'));
      expect(find.text('3 of 5 habits completed'), findsOneWidget);
    });
  });

  group('Today', () {
    testWidgets('ticking the last habit opens a leaf, and unticking takes it back', (t) async {
      await launch(t, data: sampleData(doneToday: 4));
      expect(find.text("One more and today's leaf opens."), findsOneWidget);
      await tapOn(t, find.text('Read 10 pages'));
      expect(find.text("All done. Today's leaf just opened."), findsOneWidget);
      expect(find.text('121'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      await tapOn(t, find.text('Read 10 pages'));
      expect(find.text('120'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
    });

    testWidgets('a tap after midnight shows the new day and ticks nothing', (t) async {
      final phone = await launch(
        t,
        data: sampleData(doneToday: 0),
        now: DateTime(2026, 12, 28, 23, 59),
      );
      phone.device.now = DateTime(2026, 12, 29, 0, 0, 2);
      await tapOn(t, find.text('Morning walk'));
      final app = phone.device.app;
      expect(app.today, Day.ymd(2026, 12, 29));
      expect(app.ledger.todayRecord.done, isEmpty);
      expect(app.ledger.days[Day.ymd(2026, 12, 28)]!.done, isEmpty);
    });

    testWidgets('a failed save is undone and explained', (t) async {
      final phone = await launch(t, data: sampleData());
      await t.runAsync(phone.device.store.close);
      await tapOn(t, find.text('Gym'));
      expect(find.text('That did not save. Please try again.'), findsOneWidget);
      expect(find.text('3 of 5 habits completed'), findsOneWidget);
    });

    testWidgets('a full tree says so and gains nothing more', (t) async {
      final start = Day.ymd(2025, 12, 1), today = Day.ymd(2026, 12, 28);
      final data = Snapshot(
        treeId: 'full',
        habits: const [Habit(id: 'x', name: 'Stretch', updatedAt: 1)],
        schedules: [ScheduleVersion(habitId: 'x', from: start, weekdays: 127, updatedAt: 1)],
        completions: [
          for (var d = start; d < today; d = d.next)
            Completion(habitId: 'x', day: d, done: true, updatedAt: 1),
        ],
      );
      await launch(t, data: data);
      expect(find.text('Mature tree'), findsOneWidget);
      await tapOn(t, find.text('Stretch'));
      expect(find.text('All done. Your tree is fully grown.'), findsOneWidget);
      expect(find.text('365'), findsOneWidget);
    });

    testWidgets('screen readers hear the tick and the tree', (t) async {
      final handle = t.ensureSemantics();
      await launch(t, data: sampleData());
      expect(find.bySemanticsLabel('Your tree: Sapling, 120 leaves'), findsOneWidget);
      expect(
        t.getSemantics(find.text('Gym')),
        isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
      );
      expect(t.getSemantics(find.text('Meditate')), isSemantics(isChecked: true));
      handle.dispose();
    });

    testWidgets('tapping the home screen widget returns to Today', (t) async {
      final taps = StreamController<Object?>();
      await launch(t, data: sampleData(), widgetTaps: taps.stream);
      await tapOn(t, find.text('Settings'));
      await tapOn(t, find.text('How growth and shields work'));
      taps.add(null);
      await settle(t);
      expect(find.text('3 of 5 habits completed'), findsOneWidget);
      unawaited(taps.close());
    });
  });

  group('Habits', () {
    testWidgets('adding one, with and without a name', (t) async {
      final phone = await launch(t, data: sampleData());
      await tapOn(t, find.text('Add a habit'));
      await tapOn(t, find.text('Save habit'));
      expect(find.text('Give your habit a name'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Drink water');
      await tapOn(t, find.bySemanticsLabel('Cup'));
      await tapOn(t, find.bySemanticsLabel('Violet'));
      await tapOn(t, find.text('Save habit'));
      expect(find.text('3 of 6 habits completed'), findsOneWidget);
      final h = phone.device.app.activeHabits.last;
      expect(
        (h.name, h.icon, h.color, h.reminderMinutes),
        ('Drink water', 'cup', 0xFF5D51A6, null),
      );
      expect(phone.reminders.asked, 0);
    });

    testWidgets('a reminder asks for permission only when it is missing', (t) async {
      final phone = await launch(t, data: sampleData());
      phone.reminders.isAllowed = false;
      await tapOn(t, find.text('Add a habit'));
      await t.enterText(find.byType(TextField).first, 'Drink water');
      await tapOn(t, find.byType(Switch));
      await tapOn(t, find.text('Save habit'));
      expect(phone.reminders.asked, 1);
      expect(phone.device.app.activeHabits.last.reminderMinutes, 600);
    });

    testWidgets('very long names are cut at the limit and never overflow', (t) async {
      final phone = await launch(t, data: sampleData(), size: const Size(320, 640), textScale: 1.5);
      await tapOn(t, find.text('Add a habit'));
      await t.enterText(find.byType(TextField).first, 'W' * 300);
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      await tapOn(t, find.text('Save habit'));
      expect(phone.device.app.activeHabits.last.name.length, nameLimit);
      await tapOn(t, find.text('See all habits'));
      expect(t.takeException(), isNull);
    });

    testWidgets('changing the days leaves the past alone', (t) async {
      final phone = await launch(t, data: sampleData(), home: const HabitsScreen());
      final before = phone.device.app.ledger.successfulDays;
      await tapOn(t, find.byTooltip('Options for Meditate'));
      await tapOn(t, find.text('Edit'));
      expect(find.text('6 days a week'), findsOneWidget);
      await tapOn(t, find.bySemanticsLabel('Monday'));
      await tapOn(t, find.text('Save habit'));
      expect(find.textContaining('Tue, Wed, Thu, Fri, Sat'), findsOneWidget);
      expect(phone.device.app.ledger.todayRecord.scheduled, isNot(contains('h1')));
      expect(phone.device.app.ledger.successfulDays, before);
    });

    testWidgets('archive and restore', (t) async {
      final phone = await launch(t, data: sampleData(archived: false), home: const HabitsScreen());
      await tapOn(t, find.byTooltip('Options for Gym'));
      await tapOn(t, find.text('Archive'));
      expect(find.text('Stopped 28 December'), findsOneWidget);
      expect(phone.device.app.ledger.successfulDays, 133);
      await tapOn(t, find.text('Restore'));
      expect(find.text('Mon, Wed, Fri, 18:30'), findsOneWidget);
    });

    testWidgets('delete asks first', (t) async {
      final phone = await launch(t, data: sampleData(), home: const HabitsScreen());
      await tapOn(t, find.byTooltip('Options for Gym'));
      await tapOn(t, find.text('Delete'));
      await tapOn(t, find.text('Cancel'));
      expect(find.text('Gym'), findsOneWidget);
      await tapOn(t, find.byTooltip('Options for Gym'));
      await tapOn(t, find.text('Delete'));
      await tapOn(t, find.text('Delete').last);
      expect(find.text('Gym'), findsNothing);
      expect(phone.device.app.habit('h3')!.deleted, isTrue);
    });
  });

  group('Calendar', () {
    testWidgets('moves between months and stops at both ends', (t) async {
      final handle = t.ensureSemantics();
      await launch(t, data: sampleData(), home: const HomeScreen(initialTab: 1));
      for (var i = 0; i < 9; i++) {
        await tapOn(t, find.byTooltip('Previous month'));
      }
      expect(find.text('July 2026'), findsOneWidget);
      await t.tap(find.text('1'));
      await settle(t);
      expect(find.text('Before you planted your seed.'), findsOneWidget);
      await tapOn(t, find.text('Today').first);
      expect(find.text('December 2026'), findsOneWidget);
      for (var i = 0; i < 14; i++) {
        await tapOn(t, find.byTooltip('Next month'));
      }
      expect(find.text('December 2027'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('each kind of day has its own words', (t) async {
      final handle = t.ensureSemantics();
      await launch(t, data: sampleData(), home: const HomeScreen(initialTab: 1));
      for (final (day, words) in [
        ('1', 'Complete. One leaf grew.'),
        ('2', 'A shield protected this day.'),
        ('6', 'Rest day. Nothing scheduled.'),
        ('9', 'Partly done. One leaf fell.'),
        ('10', 'Missed. One leaf fell.'),
        ('28', 'Today, still open.'),
        ('29', 'Not here yet.'),
      ]) {
        await tapOn(t, find.text(day));
        expect(find.text(words), findsOneWidget, reason: day);
        expect(
          find.bySemanticsLabel(RegExp(', $day December. ${RegExp.escape(words)}')),
          findsOneWidget,
        );
      }
      handle.dispose();
    });
  });

  group('Settings', () {
    final home = const HomeScreen(initialTab: 3);

    testWidgets('language and theme apply at once', (t) async {
      final phone = await launch(t, data: sampleData(), home: home);
      await tapOn(t, find.text('हिन्दी'));
      expect(find.text('सेटिंग'), findsWidgets);
      expect(phone.device.app.settings.language, AppLanguage.hi);
      await tapOn(t, find.text('English'));
      await tapOn(t, find.text('Theme'));
      await tapOn(t, find.text('Dark'));
      expect(Theme.of(t.element(find.text('Theme'))).brightness, Brightness.dark);
    });

    testWidgets('the evening time can be changed', (t) async {
      final phone = await launch(t, data: sampleData(), home: home);
      await tapOn(t, find.text('Evening reminder'));
      await tapOn(t, find.text('OK'));
      expect(phone.device.app.settings.eveningMinutes, 20 * 60 + 30);
      await tapOn(t, find.byType(Switch).first);
      expect(phone.device.app.settings.eveningReminder, isFalse);
    });

    testWidgets('names are hidden until they are allowed', (t) async {
      final phone = await launch(t, data: sampleData(), home: home);
      expect(phone.device.app.settings.namesInNotifications, isFalse);
      expect(phone.device.app.settings.namesOnWidget, isFalse);
      await tapOn(t, find.text('Show habit names on the widget'));
      expect(find.text('On, so you can tick habits from the widget'), findsOneWidget);
      expect(phone.device.app.settings.namesInNotifications, isFalse);
    });

    testWidgets('says when Android blocks reminders', (t) async {
      final phone = await launch(t, data: sampleData());
      phone.reminders.isAllowed = false;
      await tapOn(t, find.text('Settings'));
      expect(find.textContaining('Reminders are turned off'), findsOneWidget);
      await tapOn(t, find.text('Turn on'));
      expect(find.textContaining('Reminders are turned off'), findsNothing);
    });

    testWidgets('the last row clears the navigation buttons', (t) async {
      await launch(t, data: sampleData(), home: const HabitsScreen(), bottomInset: 48);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await t.pumpAndSettle();
      final lowest = find
          .byType(InkWell)
          .evaluate()
          .map((e) => t.getBottomLeft(find.byWidget(e.widget)).dy);
      expect(lowest.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(844 - 48));
    });

    testWidgets('offers a fix when Android may hold reminders back', (t) async {
      final phone = await launch(t, data: sampleData());
      phone.reminders.isOnTime = false;
      await tapOn(t, find.text('Settings'));
      expect(find.textContaining('up to an hour late'), findsOneWidget);
      await tapOn(t, find.text('Fix'));
      expect(find.textContaining('up to an hour late'), findsNothing);
    });

    testWidgets('mentions late reminders only when reminders are on', (t) async {
      final phone = await launch(t, data: sampleData());
      phone.reminders
        ..isAllowed = false
        ..isOnTime = false;
      await tapOn(t, find.text('Settings'));
      expect(find.textContaining('Reminders are turned off'), findsOneWidget);
      expect(find.textContaining('up to an hour late'), findsNothing);
    });

    testWidgets('adds the widget, or says how to when the launcher cannot', (t) async {
      const byHand = 'Hold an empty spot on your home screen';
      await launch(t, data: sampleData(), home: home);
      await tapOn(t, find.text('Add the widget to the home screen'));
      expect(find.textContaining(byHand), findsNothing);
      await launch(t, data: sampleData(), home: home, canAddWidget: false);
      await tapOn(t, find.text('Add the widget to the home screen'));
      expect(find.textContaining(byHand), findsOneWidget);
    });

    testWidgets('the privacy policy opens in the browser', (t) async {
      final phone = await launch(t, data: sampleData(), home: home);
      await tapOn(t, find.text('Privacy policy'));
      expect(phone.opened, ['https://habitree-519216.web.app/privacy.html']);
      expect(find.byType(SnackBar), findsNothing);
      phone.hasBrowser = false;
      await tapOn(t, find.text('Privacy policy'));
      expect(find.textContaining('habitree-519216.web.app/privacy.html'), findsOneWidget);
    });

    testWidgets('export saves to the phone, and says so only if it did', (t) async {
      final phone = await launch(t, data: sampleData(), home: home);
      phone.files.picksPlace = false;
      await tapOn(t, find.text('Export my data'));
      await tapOn(t, find.text('Save to this phone'));
      expect(find.byType(SnackBar), findsNothing);
      phone.files.failSave = StateError('full');
      await tapOn(t, find.text('Export my data'));
      await tapOn(t, find.text('Save to this phone'));
      expect(find.textContaining('did not save'), findsOneWidget);
      phone.files
        ..failSave = null
        ..picksPlace = true;
      await tapOn(t, find.text('Export my data'));
      await tapOn(t, find.text('Save to this phone'));
      expect(find.textContaining('Saved.'), findsOneWidget);
      final MapEntry(key: name, value: text) = phone.files.kept.entries.single;
      expect(name, 'habitree-2026-12-28.json');
      expect(encodeSnapshot(decodeSnapshot(text)), text);
      expect(phone.files.shared, isEmpty);
    });

    testWidgets('export gives a file that reads back the same', (t) async {
      final phone = await launch(t, data: sampleData(), home: home);
      await tapOn(t, find.text('Export my data'));
      await tapOn(t, find.text('Send to another app'));
      final MapEntry(key: name, value: text) = phone.files.shared.entries.single;
      expect(name, 'habitree-2026-12-28.json');
      expect(encodeSnapshot(decodeSnapshot(text)), text);
    });

    testWidgets('sign in, sync and sign out keep the tree on the phone', (t) async {
      final cloud = FakeCloud();
      final phone = await launch(t, data: sampleData(), home: home, cloud: cloud);
      await tapOn(t, find.text('Continue with Google'));
      expect(find.text('Backed up with Google'), findsOneWidget);
      expect(cloud.backup, isNotNull);
      cloud.failRead = StateError('offline');
      await tapOn(t, find.text('Sync now'));
      expect(find.text('Could not sync. Your progress is safe on this phone.'), findsOneWidget);
      await tapOn(t, find.text('Sign out'));
      expect(find.text('Not backed up'), findsOneWidget);
      expect(phone.device.app.ledger.points, 120);
      expect(cloud.backup, isNotNull);
    });
  });

  group('Import', () {
    Future<void> pick(WidgetTester t, Phone phone, String text) async {
      phone.files.toPick = text;
      await tapOn(t, find.text('Choose a file'));
    }

    testWidgets('damaged, foreign and newer files change nothing', (t) async {
      final phone = await launch(t, data: sampleData(), home: const ImportScreen());
      final before = phone.device.app.exportText();
      for (final bad in ['', 'hello', '[]', '{"a":1}', before.substring(0, before.length ~/ 2)]) {
        await pick(t, phone, bad);
        expect(find.textContaining('not a Habitree backup'), findsOneWidget, reason: bad);
      }
      await pick(t, phone, before.replaceFirst(RegExp(r'"version":\s*\d+'), '"version":99'));
      expect(find.textContaining('newer version of Habitree'), findsOneWidget);
      expect(phone.device.app.exportText(), before);
    });

    testWidgets('going back from the choice changes nothing', (t) async {
      final phone = await launch(t, data: sampleData(), home: const ImportScreen());
      final before = phone.device.app.exportText();
      await pick(t, phone, encodeSnapshot(other()));
      expect(find.text('10 leaves, 1 habit'), findsOneWidget);
      await tapOn(t, find.byTooltip('Back'));
      expect(phone.device.app.exportText(), before);
    });

    testWidgets('combining keeps both, and the copy brings the old tree back', (t) async {
      final phone = await launch(t, data: sampleData());
      await tapOn(t, find.text('Settings'));
      await tapOn(t, find.text('Import from a file'));
      await pick(t, phone, encodeSnapshot(other()));
      await tapOn(t, find.widgetWithText(TextButton, 'Combine both'));
      final app = phone.device.app;
      expect(app.ledger.points, 130);
      expect(app.habit('x'), isNotNull);
      await t.pump(const Duration(seconds: 5)); // The note leaves the screen.
      await t.pumpAndSettle();
      await tapOn(t, find.text('Import from a file'));
      await tapOn(t, find.text('This phone: 120 leaves, 6 habits'));
      await tapOn(t, find.text('Use the backup'));
      await tapOn(t, find.widgetWithText(TextButton, 'Use the backup'));
      expect(app.ledger.points, 120);
      expect(app.habit('x'), isNull);
    });
  });

  testWidgets('two different trees wait for a choice, then sync', (t) async {
    final cloud = FakeCloud()..backup = encodeSnapshot(other());
    final phone = await launch(t, data: sampleData(), cloud: cloud);
    await tapOn(t, find.text('Settings'));
    await tapOn(t, find.text('Continue with Google'));
    final app = phone.device.app;
    expect(app.ledger.points, 120);
    expect(cloud.writes, 0);
    await tapOn(t, find.text('Choose what to keep'));
    await tapOn(
      t,
      find.widgetWithText(TextButton, 'Combine both'),
      until: () => app.cloudConflict == null && cloud.writes > 0,
    );
    expect(app.ledger.points, 130);
    expect(app.cloudConflict, isNull);
    expect(decodeSnapshot(cloud.backup!).habits.length, 7);
    expect(find.text('Choose what to keep'), findsNothing);
  });

  group('Welcome back', () {
    Settings seen(int day) => Settings(
      onboarded: true,
      language: AppLanguage.en,
      lastOpened: Day.ymd(2026, 12, day).number,
    );

    testWidgets('greets once', (t) async {
      final phone = await launch(
        t,
        data: sampleData(today: Day.ymd(2026, 12, 11), doneToday: 0),
        now: DateTime(2026, 12, 11, 8),
        settings: seen(10),
      );
      expect(find.text('Today is a fresh start.'), findsOneWidget);
      await tapOn(t, find.text('Start today'));
      expect(find.text('0 of 5 habits completed'), findsOneWidget);
      await t.runAsync(phone.device.reopen);
      expect(phone.device.app.welcome, isNull);
    });

    testWidgets('says nothing after a complete or rest day', (t) async {
      final phone = await launch(t, data: sampleData(doneToday: 0), settings: seen(26));
      expect(phone.device.app.welcome, isNull);
      expect(find.text('0 of 5 habits completed'), findsOneWidget);
    });

    testWidgets('a seed that had no leaf to lose is told so', (t) async {
      final day = Day.ymd(2026, 12, 27);
      await launch(
        t,
        data: Snapshot(
          treeId: 'n',
          habits: const [Habit(id: 'x', name: 'Stretch', updatedAt: 1)],
          schedules: [ScheduleVersion(habitId: 'x', from: day, weekdays: 127, updatedAt: 1)],
        ),
        settings: seen(27),
      );
      expect(
        find.text('Yesterday was not finished, but there was no leaf to lose.'),
        findsOneWidget,
      );
    });
  });
}
