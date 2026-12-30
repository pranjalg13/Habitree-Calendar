@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/ui/app.dart';
import 'package:habitree/ui/screens/growth.dart';
import 'package:habitree/ui/screens/habit_form.dart';
import 'package:habitree/ui/screens/habits.dart';
import 'package:habitree/ui/screens/import.dart';
import 'package:habitree/ui/screens/merge.dart';
import 'package:habitree/ui/screens/onboarding.dart';
import 'package:material_ui/material_ui.dart';

import 'living_tree_test.dart' show oneHabit;
import 'ui_helpers.dart';

/// The backup in the design's merge screen: 41 leaves, 2 habits, last used 30 April.
Snapshot olderBackup() {
  final start = Day.ymd(2026, 3, 1);
  return Snapshot(
    treeId: 'older',
    habits: const [
      Habit(id: 'a', name: 'Stretch', updatedAt: 1),
      Habit(id: 'b', name: 'Write', position: 1, updatedAt: 1),
    ],
    schedules: [
      for (final id in ['a', 'b']) ...[
        ScheduleVersion(habitId: id, from: start, weekdays: 127, updatedAt: 1),
        ScheduleVersion(
          habitId: id,
          from: Day.ymd(2026, 5, 1),
          weekdays: 127,
          active: false,
          updatedAt: 1,
        ),
      ],
    ],
    completions: [
      for (var day = start; day < Day.ymd(2026, 5, 1); day = day.next)
        if (day >= Day.ymd(2026, 3, 21))
          for (final id in ['a', 'b']) Completion(habitId: id, day: day, done: true, updatedAt: 1),
    ],
  );
}

void main() {
  setUpAll(loadFonts);

  const hindi = Settings(onboarded: true, language: AppLanguage.hi);

  void shot(
    String name, {
    Snapshot Function()? data,
    Settings settings = const Settings(onboarded: true, language: AppLanguage.en),
    DateTime? now,
    Size size = const Size(390, 844),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Widget? home,
    bool moving = false,
    Future<void> Function(WidgetTester)? then,
  }) => testWidgets(name, (tester) async {
    await launch(
      tester,
      data: (data ?? sampleData)(),
      settings: settings,
      now: now,
      size: size,
      textScale: textScale,
      brightness: brightness,
      home: home,
      moving: moving,
    );
    await then?.call(tester);
    await expectLater(find.byType(HabitreeApp), matchesGoldenFile('goldens/$name.png'));
  });

  Snapshot inHindi() => sampleData(names: sampleNamesHindi);
  Snapshot nothing() => const Snapshot(treeId: 'new');

  shot('today', home: const HomeScreen());
  shot('today_done', data: () => sampleData(doneToday: 5));
  shot('today_dark', brightness: Brightness.dark);
  shot('today_mature', data: () => oneHabit(leaves: 365, doneToday: true));
  shot('today_young_tree', data: () => oneHabit(leaves: 240, doneToday: true));
  shot('today_moving', moving: true, then: (t) => t.pump(const Duration(seconds: 5)));
  shot(
    'today_moving_dark',
    data: () => oneHabit(leaves: 365, doneToday: true),
    brightness: Brightness.dark,
    moving: true,
    then: (t) => t.pump(const Duration(seconds: 5)),
  );
  shot('today_hindi', data: inHindi, settings: hindi);
  shot('today_empty', data: nothing);
  shot(
    'today_rest',
    data: () => sampleData(today: Day.ymd(2026, 12, 27)),
    now: DateTime(2026, 12, 27, 9),
  );
  shot('today_large_text', textScale: 2);
  shot('today_small_phone', size: const Size(320, 568));
  shot('today_tablet', size: const Size(840, 1100));
  shot(
    'calendar',
    home: const HomeScreen(initialTab: 1),
    then: (t) async {
      await t.tap(find.text('9'));
      await t.pumpAndSettle();
    },
  );
  shot(
    'calendar_dark',
    home: const HomeScreen(initialTab: 1),
    brightness: Brightness.dark,
    then: (t) async {
      await t.tap(find.text('2'));
      await t.pumpAndSettle();
    },
  );
  shot('calendar_hindi', data: inHindi, settings: hindi, home: const HomeScreen(initialTab: 1));
  shot('calendar_large_text', textScale: 2, home: const HomeScreen(initialTab: 1));
  shot('statistics', home: const HomeScreen(initialTab: 2));
  shot('statistics_dark', home: const HomeScreen(initialTab: 2), brightness: Brightness.dark);
  shot('statistics_hindi', settings: hindi, home: const HomeScreen(initialTab: 2));
  shot('statistics_empty', data: nothing, home: const HomeScreen(initialTab: 2));
  shot('settings', size: const Size(390, 1360), home: const HomeScreen(initialTab: 3));
  shot(
    'settings_hindi',
    settings: hindi,
    size: const Size(390, 1360),
    home: const HomeScreen(initialTab: 3),
  );
  shot(
    'settings_dark',
    brightness: Brightness.dark,
    size: const Size(390, 1360),
    home: const HomeScreen(initialTab: 3),
  );
  shot('growth', size: const Size(390, 920), home: const GrowthScreen());
  shot('growth_hindi', settings: hindi, size: const Size(390, 920), home: const GrowthScreen());
  shot(
    'habits',
    home: const HabitsScreen(),
    then: (t) async {
      await t.tap(find.byTooltip('Options for Meditate'));
      await t.pumpAndSettle();
    },
  );
  shot(
    'habit_form',
    home: const HabitFormScreen(),
    then: (t) async {
      await t.enterText(find.byType(TextField).first, 'Drink 8 glasses of water');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
    },
  );
  shot('habit_form_hindi_large', settings: hindi, textScale: 1.6, home: const HabitFormScreen());
  shot(
    'merge',
    home: MergeScreen(incoming: olderBackup(), source: MergeSource.cloud),
  );
  shot('import', home: const ImportScreen());

  const fresh = Settings(language: AppLanguage.en);
  const freshHindi = Settings(language: AppLanguage.hi);
  for (var step = 1; step <= 5; step++) {
    shot(
      'start_$step',
      data: nothing,
      settings: fresh,
      home: OnboardingScreen(initialStep: step),
    );
    shot(
      'start_${step}_hindi',
      data: nothing,
      settings: freshHindi,
      home: OnboardingScreen(initialStep: step),
    );
  }
  for (final (name, settings) in [('start_on_time', fresh), ('start_on_time_hindi', freshHindi)]) {
    shot(
      name,
      data: nothing,
      settings: settings,
      home: const OnboardingScreen(initialStep: 4, initialOnTime: true),
    );
  }
  shot(
    'start_1_small_large',
    data: nothing,
    settings: freshHindi,
    textScale: 1.6,
    size: const Size(320, 568),
  );
  shot(
    'start_2_dark',
    data: nothing,
    settings: fresh,
    brightness: Brightness.dark,
    home: const OnboardingScreen(initialStep: 2),
  );

  Settings seen(int month, int day, {AppLanguage language = AppLanguage.en}) =>
      Settings(onboarded: true, language: language, lastOpened: Day.ymd(2026, month, day).number);
  shot(
    'back_partial',
    data: () => sampleData(today: Day.ymd(2026, 12, 10), doneToday: 0),
    settings: seen(12, 9),
    now: DateTime(2026, 12, 10, 8),
  );
  shot(
    'back_shield',
    data: () => sampleData(today: Day.ymd(2026, 12, 3), doneToday: 0),
    settings: seen(12, 2),
    now: DateTime(2026, 12, 3, 8),
  );
  shot(
    'back_away_hindi',
    data: () => sampleData(today: Day.ymd(2026, 12, 20), doneToday: 0),
    settings: seen(12, 1, language: AppLanguage.hi),
    now: DateTime(2026, 12, 20, 8),
  );
}
