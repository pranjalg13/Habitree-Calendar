import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import 'habit_form.dart';

enum _Action { edit, archive, delete }

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final l = context.l;
    final active = app.activeHabits, archived = app.archivedHabits;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(l.allHabits),
            Expanded(
              child: FillScroll(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                bottom: [
                  HbButton(
                    l.addHabit,
                    icon: 'plus',
                    onPressed: () => open(context, const HabitFormScreen()),
                  ),
                ],
                children: [
                  if (active.isEmpty) ...[
                    const SizedBox(height: 12),
                    SectionTitle(l.noHabits, size: 20),
                    Text(l.noHabitsBody, style: text(16, color: context.hb.inkMuted)),
                  ],
                  for (final h in active) _Row(h),
                  if (archived.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    SectionTitle(l.archived),
                    for (final h in archived) _Row(h, archived: true),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.habit, {this.archived = false});
  final Habit habit;
  final bool archived;

  Future<void> _act(BuildContext context, _Action action) async {
    final app = context.app;
    switch (action) {
      case _Action.edit:
        open(context, HabitFormScreen(habit: habit));
      case _Action.archive:
        await saved(context, app.archive(habit.id));
      case _Action.delete:
        final sure = await showDialog<bool>(
          context: context,
          builder: (_) => _DeleteDialog(habit.name),
        );
        if (sure == true && context.mounted) await saved(context, app.delete(habit.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = context.hb;
    final l = context.l;
    final version = app.plan.versionOn(habit.id, app.today);
    final details = archived
        ? l.stoppedOn(context.dayAndMonth(version!.from))
        : [
            context.daysText(version?.weekdays ?? ScheduleVersion.everyDay),
            if (habit.reminderMinutes != null) context.clock(habit.reminderMinutes!),
          ].join(', ');
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          HabitDisc(
            icon: habit.icon,
            color: archived ? HbColors.light.inkMuted : Color(habit.color),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(habit.name, style: text(18, weight: 600, height: 1.3)),
                Text(details, style: text(15, height: 1.3, color: c.inkMuted)),
              ],
            ),
          ),
          if (archived)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: c.primary,
                minimumSize: const Size(48, 48),
                textStyle: text(16, weight: 700),
              ),
              onPressed: () => saved(context, app.restore(habit.id)),
              child: Text(l.restore),
            ),
          _Menu(habit: habit, archived: archived, onChosen: (a) => _act(context, a)),
        ],
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.habit, required this.archived, required this.onChosen});
  final Habit habit;
  final bool archived;
  final ValueChanged<_Action> onChosen;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final l = context.l;
    PopupMenuItem<_Action> item(_Action value, String title, [String? body]) => PopupMenuItem(
      value: value,
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: text(17, weight: 600, height: 1.25, color: c.ink)),
          if (body != null) Text(body, style: text(14, height: 1.25, color: c.inkMuted)),
        ],
      ),
    );
    return Transform.translate(
      offset: const Offset(10, 0),
      child: PopupMenuButton<_Action>(
        tooltip: l.optionsFor(habit.name),
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        position: PopupMenuPosition.under,
        constraints: const BoxConstraints(minWidth: 200, maxWidth: 310),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.line),
        ),
        onSelected: onChosen,
        itemBuilder: (_) => [
          if (!archived) item(_Action.edit, l.edit),
          if (!archived) item(_Action.archive, l.archive, l.archiveBody),
          item(_Action.delete, l.delete, l.deleteBody),
        ],
        child: SizedBox.square(
          dimension: 48,
          child: Center(child: HbIcon('dots', color: c.ink, stroke: 3.4)),
        ),
      ),
    );
  }
}

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog(this.name);
  final String name;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      backgroundColor: context.hb.surface,
      scrollable: true,
      title: Text(l.deleteTitle(name), style: display(22)),
      content: Text(l.deleteWarning, style: text(16)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.delete),
        ),
      ],
    );
  }
}
