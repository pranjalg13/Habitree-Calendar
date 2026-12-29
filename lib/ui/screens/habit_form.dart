import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../domain/models.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/habit_fields.dart';
import '../widgets/icons.dart';

const habitColors = [0xFFB4511B, 0xFF1F7484, 0xFFA93A5C, 0xFF6A5A1C, 0xFF5D51A6, 0xFF2A7042];

class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key, this.habit});

  /// The habit to change, or null for a new one.
  final Habit? habit;

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  late final _name = TextEditingController(text: widget.habit?.name);
  late final _note = TextEditingController(text: widget.habit?.note);
  late var _kind = widget.habit?.kind ?? HabitKind.build;
  late var _icon = widget.habit?.icon ?? habitIcons.first;
  late var _color = widget.habit?.color ?? habitColors[1];
  late var _remind = widget.habit?.reminderMinutes != null;
  late var _minutes = widget.habit?.reminderMinutes ?? 10 * 60;
  int? _days;
  bool _tried = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.app;
    _days ??= widget.habit == null
        ? ScheduleVersion.everyDay
        : app.plan.versionOn(widget.habit!.id, app.today)?.weekdays ?? ScheduleVersion.everyDay;
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    if (_name.text.trim().isEmpty || _days == 0) return;
    setState(() => _saving = true);
    final scope = HabitreeScope.of(context);
    final app = scope.app;
    final draft = HabitDraft(
      name: _name.text,
      note: _note.text,
      kind: _kind,
      icon: _icon,
      color: _color,
      weekdays: _days!,
      reminderMinutes: _remind ? _minutes : null,
    );
    final old = widget.habit;
    final ok = await saved(
      context,
      old == null ? app.addHabit(draft) : app.editHabit(old.id, draft),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) return;
    Navigator.pop(context);
    if (_remind && !await scope.reminders.allowed()) await scope.reminders.askPermission();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final l = context.l;
    // White has to stay readable on it, so dark mode uses the darker of the two grays.
    final unpicked = HbColors.light.inkMuted;
    final iconNames = {
      'water': l.iconWater,
      'walk': l.iconShoe,
      'book': l.iconBook,
      'calm': l.iconSitting,
      'cup': l.iconCup,
      'gym': l.iconDumbbell,
    };
    final colorNames = [
      l.optionsColorRust,
      l.optionsColorTeal,
      l.optionsColorRose,
      l.optionsColorOlive,
      l.optionsColorViolet,
      l.optionsColorLeaf,
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(widget.habit == null ? l.newHabit : l.editHabit),
            Expanded(
              child: FillScroll(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
                bottom: [HbButton(l.saveHabit, onPressed: _save, busy: _saving)],
                children: [
                  KindPicker(value: _kind, onChanged: (v) => setState(() => _kind = v)),
                  const SizedBox(height: 15),
                  NameField(
                    controller: _name,
                    error: _tried && _name.text.trim().isEmpty ? l.nameNeeded : null,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 15),
                  LabelledField(
                    label: l.note,
                    extra: l.optional,
                    controller: _note,
                    hint: l.noteHint,
                    limit: noteLimit,
                  ),
                  const SizedBox(height: 15),
                  FieldLabel(l.iconAndColor),
                  const SizedBox(height: 4),
                  _PickRow([
                    for (final name in habitIcons)
                      _Pick(
                        label: iconNames[name]!,
                        on: name == _icon,
                        onTap: () => setState(() => _icon = name),
                        child: HabitDisc(
                          icon: name,
                          color: name == _icon ? Color(_color) : unpicked,
                        ),
                      ),
                  ]),
                  _PickRow([
                    for (final (i, color) in habitColors.indexed)
                      _Pick(
                        label: colorNames[i],
                        on: color == _color,
                        onTap: () => setState(() => _color = color),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: Color(color), shape: BoxShape.circle),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 15),
                  DaysPicker(
                    value: _days!,
                    error: _tried,
                    onChanged: (v) => setState(() => _days = v),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FieldLabel(l.reminder),
                              Text(
                                l.onlyThisHabit,
                                style: text(16, height: 1.3, color: c.inkMuted),
                              ),
                            ],
                          ),
                        ),
                        if (_remind)
                          TimeButton(
                            minutes: _minutes,
                            onChanged: (v) => setState(() => _minutes = v),
                          ),
                        const SizedBox(width: 12),
                        Semantics(
                          label: l.reminder,
                          child: Switch(
                            value: _remind,
                            onChanged: (v) => setState(() => _remind = v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickRow extends StatelessWidget {
  const _PickRow(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [for (final child in children) Flexible(child: child)],
  );
}

class _Pick extends StatelessWidget {
  const _Pick({required this.label, required this.on, required this.onTap, required this.child});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    checked: on,
    inMutuallyExclusiveGroup: true,
    excludeSemantics: true,
    onTap: onTap,
    child: InkResponse(
      onTap: onTap,
      radius: 26,
      child: Container(
        width: 50,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(width: 2.5, color: on ? context.hb.ink : Colors.transparent),
        ),
        child: child,
      ),
    ),
  );
}
