import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../domain/models.dart';
import '../../domain/tree_shape.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/day_mark.dart';
import '../widgets/icons.dart';
import '../widgets/living_tree.dart';
import '../widgets/tree.dart';
import 'habit_form.dart';
import 'habits.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Birdsong(child: _Header()),
            _Sheet(),
          ],
        ),
      ),
    ),
  );
}

class _Header extends StatefulWidget {
  const _Header();

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  bool? _leafFell;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_leafFell != null) return;
    final app = context.app;
    final sounds = HabitreeScope.of(context).sounds;
    _leafFell = app.takeFallenLeaf();
    if (!app.settings.sounds) return;
    sounds.prepare(app.ledger.todayRecord.scheduled.length);
    if (_leafFell!) sounds.fall();
  }

  /// Someone who taps the tree wants to hear it, so this says why they cannot. A tick is not
  /// about the sound and stays without a word.
  Future<void> _rustle() async {
    if (!context.app.settings.sounds) return;
    final sounds = HabitreeScope.of(context).sounds..rustle();
    final quiet = await sounds.quiet();
    if (quiet != null && mounted) showNote(context, context.quietWords(quiet));
  }

  /// The largest size up to [usual] at which the crown stays clear of the words beside
  /// and above it. [trunk] is where the trunk stands, and [room] the height under the title.
  static double _fit(TreeShape shape, double usual, double trunk, double room) {
    var left = 500.0, top = 1000.0;
    for (final leaf in shape.leaves) {
      left = math.min(left, leaf.base.x - leaf.length * .6);
      top = math.min(top, leaf.base.y - leaf.length * .6);
    }
    final beside = (trunk - 128) * 1000 / math.max(1, 500 - left);
    final below = room * 1000 / math.max(1, 1000 - top);
    return math.min(usual, math.min(beside, below));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ledger = app.ledger;
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    final width = MediaQuery.sizeOf(context).width;
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    // Smaller on narrow phones. With large text the figures need the full width, so the
    // tree stands below them.
    final usual = large
        ? 230.0
        : width >= 390
        ? 330.0
        : 330 - (390 - width) * 1.15;
    final grownToday = ledger.todayComplete && ledger.points < ledger.rules.matureAt;
    final trunk = width > 600 ? width / 2 : width - usual * .403;
    final size = large || width > 600
        ? usual
        : _fit(
            TreeView.shapeFor(ledger.points, grownToday: grownToday),
            usual,
            trunk,
            // The header without the date and title, and with the roots below its edge.
            314 + 24 - 80,
          );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The hills run on behind the rounded corners of the sheet below.
        Positioned.fill(
          bottom: -46,
          child: LivingTree(
            leaves: ledger.points,
            done: ledger.todayRecord.done.length,
            stage: ledger.stage.index,
            grownToday: grownToday,
            moves: app.settings.movement && !MediaQuery.disableAnimationsOf(context),
            leafFell: _leafFell!,
            treeLeft: trunk - size / 2,
            treeBottom: 22,
            treeSize: size,
            label: l.treeLabel(context.stageName(ledger.stage), ledger.points),
            onTap: _rustle,
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: 314 + top, minWidth: double.infinity),
          child: Padding(
            padding: EdgeInsets.fromLTRB(22, 14 + top, 22, large && width <= 600 ? 170 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.longDay(app.today), style: text(15, weight: 500)),
                Semantics(
                  header: true,
                  child: Text(
                    context.stageName(ledger.stage),
                    style: display(34, weight: 700, height: 1.15),
                  ),
                ),
                const SizedBox(height: 20),
                _Stat(ledger.points, l.leavesOf(ledger.points, ledger.rules.matureAt)),
                const SizedBox(height: 3),
                _Stat(ledger.streak, l.dayStreak),
                const SizedBox(height: 3),
                _Stat(ledger.shields, l.shieldsOf(ledger.shields, ledger.rules.maxShields)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text('$value', style: display(27, weight: 700, height: 1.12)),
        const SizedBox(width: 7),
        Text(label, style: text(14, weight: 500, height: 1.2)),
      ],
    ),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = context.hb;
    final l = context.l;
    final record = app.ledger.todayRecord;
    final done = record.done.length, total = record.scheduled.length;
    final none = app.activeHabits.isEmpty;
    final rest = total == 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              none
                                  ? l.noHabits
                                  : rest
                                  ? l.restToday
                                  : l.habitsCompleted(done, total),
                              style: display(21, height: 1.25),
                            ),
                          ),
                          if (total > 0 && total <= 7) LeafPips(done: done, total: total),
                        ],
                      ),
                      Text(
                        none
                            ? l.noHabitsBody
                            : rest
                            ? l.restTodayBody
                            : _message(context, app),
                        style: text(16, height: 1.45, color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                for (final id in record.scheduled)
                  _HabitRow(habit: app.habit(id)!, done: record.done.contains(id)),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    _TextLink(
                      l.addHabit,
                      icon: 'plus',
                      color: c.primary,
                      onTap: () => open(context, const HabitFormScreen()),
                    ),
                    _TextLink(
                      l.seeAllHabits,
                      color: c.inkMuted,
                      onTap: () => open(context, const HabitsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _message(BuildContext context, AppController app) {
    final l = context.l;
    final ledger = app.ledger;
    final record = ledger.todayRecord;
    final left = record.scheduled.length - record.done.length;
    final full = ledger.points >= ledger.rules.matureAt;
    if (left == 0) return full ? l.msgAllDoneMature : l.msgAllDone;
    if (record.done.isEmpty) return l.msgFresh;
    if (full) return l.dayOpen;
    return left == 1 ? l.msgAlmost : l.msgMore(left);
  }
}

class _TextLink extends StatelessWidget {
  const _TextLink(this.label, {required this.color, required this.onTap, this.icon});
  final String label;
  final String? icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: color,
      minimumSize: const Size(0, 52),
      padding: EdgeInsets.zero,
      textStyle: text(16, weight: icon == null ? 600 : 700),
    ),
    onPressed: onTap,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          HbIcon(icon!, size: 22, color: color, stroke: 2.4),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(label)),
      ],
    ),
  );
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({required this.habit, required this.done});
  final Habit habit;
  final bool done;

  void _toggle(BuildContext context) {
    final app = context.app;
    final sounds = HabitreeScope.of(context).sounds;
    final before = app.ledger;
    // The records change at once. Only the saving takes time.
    saved(context, app.toggle(habit.id, shownDay: app.today));
    final after = app.ledger;
    final count = after.todayRecord.done.length;
    if (!app.settings.sounds || count == before.todayRecord.done.length) return;
    if (count < before.todayRecord.done.length) return sounds.untick(count);
    sounds.tick(count);
    if (after.todayComplete) sounds.grow(newStage: after.stage != before.stage);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final side = habit.kind == HabitKind.avoid
        ? context.l.avoid
        : habit.reminderMinutes == null
        ? null
        : context.clock(habit.reminderMinutes!);
    return MergeSemantics(
      child: Semantics(
        checked: done,
        child: InkWell(
          onTap: () => _toggle(context),
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                HabitDisc(icon: habit.icon, color: Color(habit.color), size: 38),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: text(18, weight: 600, height: 1.3, color: done ? c.inkMuted : null),
                      ),
                      if (habit.note.isNotEmpty)
                        Text(
                          habit.note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text(14, height: 1.3, color: c.inkMuted),
                        ),
                    ],
                  ),
                ),
                if (side != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(side, style: text(14, color: c.inkMuted)),
                  ),
                const SizedBox(width: 13),
                _CheckBox(done),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox(this.on);
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? context.hb.primary : null,
      border: on ? null : Border.all(color: context.hb.edge, width: 2),
      borderRadius: BorderRadius.circular(9),
    ),
    child: on ? HbIcon('check', size: 21, stroke: 2.6, color: context.hb.onPrimary) : null,
  );
}
