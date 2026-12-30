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

import 'ui_helpers.dart';

/// Every screen in both languages, in shapes where text is most likely to be cut off.
/// Flutter fails a test by itself when anything overflows.
void main() {
  setUpAll(loadFonts);

  final screens = <String, Widget?>{
    'today': null,
    'calendar': const HomeScreen(initialTab: 1),
    'statistics': const HomeScreen(initialTab: 2),
    'settings': const HomeScreen(initialTab: 3),
    'growth': const GrowthScreen(),
    'habits': const HabitsScreen(),
    'habit form': const HabitFormScreen(),
    'import': const ImportScreen(),
    'merge': MergeScreen(incoming: sampleData(), source: MergeSource.cloud),
    for (var i = 1; i <= 5; i++) 'start $i': OnboardingScreen(initialStep: i),
    'start on time': const OnboardingScreen(initialStep: 4, initialOnTime: true),
  };
  const shapes = {
    'small phone, double text': (Size(320, 568), 2.0),
    'sideways': (Size(740, 360), 1.0),
    'sideways, large text': (Size(740, 360), 1.6),
    'tablet': (Size(1000, 1300), 1.3),
  };

  Settings settings(AppLanguage language) => Settings(onboarded: true, language: language);

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final language in [AppLanguage.en, AppLanguage.hi]) {
      testWidgets('$name fits, ${language.name}', (t) async {
        for (final (size, scale) in shapes.values) {
          await launch(
            t,
            data: sampleData(names: language == AppLanguage.hi ? sampleNamesHindi : sampleNames),
            settings: settings(language),
            home: screen,
            size: size,
            textScale: scale,
            // Android's three buttons, which the app draws behind.
            bottomInset: 48,
          );
          await t.pumpWidget(const SizedBox());
        }
      });
    }

    for (final brightness in Brightness.values) {
      testWidgets('$name is easy to tap, ${brightness.name}', (t) async {
        final handle = t.ensureSemantics();
        await launch(
          t,
          data: sampleData(),
          settings: settings(AppLanguage.en),
          home: screen,
          brightness: brightness,
        );
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  }

  testWidgets('welcome back fits', (t) async {
    for (final language in [AppLanguage.en, AppLanguage.hi]) {
      for (final (size, scale) in shapes.values) {
        for (final last in [2, 9]) {
          final day = Day.ymd(2026, 12, last + 1);
          await launch(
            t,
            data: sampleData(today: day, doneToday: 0),
            now: DateTime(2026, 12, last + 1, 8),
            settings: settings(language).copyWith(lastOpened: day.previous.number),
            size: size,
            textScale: scale,
          );
          await t.pumpWidget(const SizedBox());
        }
      }
    }
  });

  testWidgets('forty habits scroll', (t) async {
    final from = Day.ymd(2026, 12, 1);
    await launch(
      t,
      data: Snapshot(
        treeId: 'many',
        habits: [
          for (var i = 0; i < 40; i++)
            Habit(id: 'x$i', name: 'Habit $i', position: i, updatedAt: 1),
        ],
        schedules: [
          for (var i = 0; i < 40; i++)
            ScheduleVersion(habitId: 'x$i', from: from, weekdays: 127, updatedAt: 1),
        ],
      ),
    );
    await tapOn(t, find.text('Habit 39'));
    expect(find.text('1 of 40 habits completed', skipOffstage: false), findsOneWidget);
  });
}
