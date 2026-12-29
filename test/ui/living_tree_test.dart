import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/domain/day.dart';
import 'package:habitree/domain/models.dart';
import 'package:habitree/services/sounds.dart';
import 'package:habitree/ui/widgets/living_tree.dart';
import 'package:habitree/ui/widgets/tree.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

const on = Settings(onboarded: true, language: AppLanguage.en);

void main() {
  setUpAll(loadFonts);

  /// Lets the scene run without waiting for it to stop.
  Future<void> run(WidgetTester t, [int milliseconds = 500]) async {
    for (var i = 0; i < milliseconds / 50; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> press(WidgetTester t, String words) async {
    await t.tap(find.text(words).last);
    await settle(t, moving: true);
  }

  Offset middleOfCrown(WidgetTester t) => t.getCenter(find.bySemanticsLabel(RegExp('^Your tree')));

  testWidgets('each tick climbs, and the last one opens the leaf', (t) async {
    final phone = await launch(t, data: sampleData(), moving: true);
    await press(t, 'Gym');
    expect(phone.sounds.heard, ['tick 4']);
    await press(t, 'Read 10 pages');
    expect(phone.sounds.heard, ['tick 4', 'tick 5', 'grow']);
    await run(t, 3000);
    await press(t, 'Read 10 pages');
    expect(phone.sounds.heard.last, 'untick 4');
    expect(t.takeException(), isNull);
  });

  testWidgets('a new stage gets the larger sound', (t) async {
    final phone = await launch(t, data: oneHabit(leaves: 59), moving: true);
    expect(find.text('Seedling'), findsOneWidget);
    await press(t, 'Stretch');
    expect(find.text('Sapling'), findsOneWidget);
    expect(phone.sounds.heard, ['tick 1', 'grow stage']);
    await run(t, 3000);
    expect(t.takeException(), isNull);
  });

  testWidgets('tapping the tree rustles it', (t) async {
    final phone = await launch(t, data: sampleData(), moving: true);
    await t.tapAt(middleOfCrown(t));
    await run(t);
    expect(phone.sounds.heard, ['rustle']);
  });

  testWidgets('a quiet phone is explained when the tree is tapped', (t) async {
    final phone = await launch(t, data: sampleData(), moving: true);
    await t.tapAt(middleOfCrown(t));
    await run(t);
    expect(find.byType(SnackBar), findsNothing);
    phone.sounds.isQuiet = Quiet.silent;
    await press(t, 'Gym');
    expect(find.byType(SnackBar), findsNothing);
    await t.tapAt(middleOfCrown(t));
    await run(t);
    expect(find.textContaining('on silent or vibrate'), findsOneWidget);
    await press(t, 'Settings');
    await t.dragUntilVisible(
      find.text('Sounds'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    expect(find.textContaining('on silent or vibrate'), findsWidgets);
  });

  testWidgets('sounds off means no sounds, and the scene still moves', (t) async {
    final phone = await launch(
      t,
      data: sampleData(),
      settings: on.copyWith(sounds: false, birdsong: false),
      moving: true,
    );
    await press(t, 'Gym');
    await t.tapAt(middleOfCrown(t));
    await run(t);
    expect(phone.sounds.heard, isEmpty);
    expect(phone.sounds.playing, isNull);
    expect(t.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('it stands still if the phone or the person asks for that', (t) async {
    await launch(t, data: sampleData());
    expect(find.byType(TreeView), findsOneWidget);
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('it stands still with the setting off', (t) async {
    await launch(t, data: sampleData(), settings: on.copyWith(movement: false), moving: true);
    expect(find.byType(TreeView), findsOneWidget);
    await run(t);
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('birds sing only while the tree is on screen', (t) async {
    final phone = await launch(t, data: sampleData(), moving: true);
    expect(phone.sounds.playing, Background.birds);
    await press(t, 'Calendar');
    await run(t);
    expect(phone.sounds.playing, isNull);
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'nothing may move out of sight');
    await press(t, 'Today');
    expect(phone.sounds.playing, Background.birds);
    // A page on top of Today.
    await press(t, 'See all habits');
    await run(t);
    expect(phone.sounds.playing, isNull);
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'nothing may move under a page');
    await t.binding.handlePopRoute();
    await run(t);
    expect(phone.sounds.playing, Background.birds);
    for (final (state, playing) in [
      (AppLifecycleState.inactive, Background.birds),
      (AppLifecycleState.hidden, null),
      (AppLifecycleState.paused, null),
      (AppLifecycleState.hidden, null),
      (AppLifecycleState.inactive, null),
      (AppLifecycleState.resumed, Background.birds),
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
      await settle(t, moving: true);
      expect(phone.sounds.playing, playing, reason: '$state');
    }
  });

  testWidgets('crickets in the dark theme', (t) async {
    final phone = await launch(t, data: sampleData(), brightness: Brightness.dark, moving: true);
    expect(phone.sounds.playing, Background.crickets);
  });

  testWidgets('a leaf falls once after a missed day', (t) async {
    final phone = await launch(
      t,
      data: oneHabit(leaves: 20, today: Day.ymd(2026, 12, 27)),
      settings: on.copyWith(lastOpened: Day.ymd(2026, 12, 27).number),
      moving: true,
    );
    expect(phone.sounds.heard, isEmpty);
    await press(t, 'Start today');
    expect(phone.sounds.heard, ['fall']);
    await run(t, 8000);
    await press(t, 'Calendar');
    await press(t, 'Today');
    expect(phone.sounds.heard, ['fall']);
    expect(t.takeException(), isNull);
  });

  testWidgets('every size of tree can move, open and fall, by day and night', (t) async {
    for (final n in [0, 1, 2, 14, 15, 60, 150, 364]) {
      for (final brightness in Brightness.values) {
        await launch(
          t,
          data: oneHabit(leaves: n),
          brightness: brightness,
          moving: true,
        );
        await press(t, 'Stretch');
        await run(t, 1500);
        expect(t.takeException(), isNull, reason: '$n leaves');
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('the crown of a large tree leaves the words readable', (t) async {
    for (final size in const [Size(320, 568), Size(360, 740), Size(390, 844), Size(430, 930)]) {
      for (final n in [150, 240, 365]) {
        await launch(
          t,
          data: oneHabit(leaves: n, doneToday: true),
          size: size,
        );
        final tree = t.widget<LivingTree>(find.byType(LivingTree));
        expect(tree.treeSize, greaterThan(size.width * .5), reason: '$n leaves on $size');
        final shape = TreeView.shapeFor(n, grownToday: tree.grownToday);
        final box = t.getRect(find.byType(TreeView));
        final title = t.getRect(find.text(n == 365 ? 'Mature tree' : 'Young tree'));
        final streak = t.getRect(find.text('day streak'));
        for (final leaf in shape.leaves) {
          final at = box.topLeft + Offset(leaf.base.x, leaf.base.y) * box.width / 1000;
          expect(title.contains(at), isFalse, reason: 'title, $n leaves on $size');
          expect(streak.contains(at), isFalse, reason: 'streak, $n leaves on $size');
        }
        await t.pumpWidget(const SizedBox());
      }
    }
  });
}

/// One habit, done every day until the tree has [leaves] leaves, and on [today] too with
/// [doneToday].
Snapshot oneHabit({required int leaves, Day? today, bool doneToday = false}) {
  final now = today ?? Day.ymd(2026, 12, 28);
  final last = doneToday ? now : now.previous;
  final first = last.plus(1 - leaves);
  return Snapshot(
    treeId: 'one',
    habits: const [Habit(id: 's', name: 'Stretch', updatedAt: 1)],
    schedules: [
      ScheduleVersion(habitId: 's', from: leaves == 0 ? now : first, weekdays: 127, updatedAt: 1),
    ],
    completions: [
      for (var day = first; day <= last; day = day.next)
        Completion(habitId: 's', day: day, done: true, updatedAt: 1),
    ],
  );
}
