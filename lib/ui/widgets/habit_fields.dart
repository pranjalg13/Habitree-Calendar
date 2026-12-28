import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../format.dart';
import '../theme.dart';

const int nameLimit = 80;
const int noteLimit = 200;

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key, this.extra});
  final String label;
  final String? extra;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: label,
      style: text(15, weight: 700),
      children: [
        if (extra != null)
          TextSpan(text: ' $extra', style: text(15, color: context.hb.inkMuted)),
      ],
    ),
  );
}

/// One of a few choices, filled when it is on.
class ChoiceButton extends StatelessWidget {
  const ChoiceButton(this.label, {super.key, required this.on, required this.onTap, this.size = 17});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: on,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: EdgeInsets.symmetric(horizontal: size < 17 ? 12 : 6, vertical: 6),
          backgroundColor: on ? c.primary : Colors.transparent,
          foregroundColor: on ? c.onPrimary : c.ink,
          side: BorderSide(color: on ? c.primary : c.edge, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: text(size, weight: 600, height: 1.25),
        ),
        onPressed: onTap,
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

class KindPicker extends StatelessWidget {
  const KindPicker({super.key, required this.value, required this.onChanged});
  final HabitKind value;
  final ValueChanged<HabitKind> onChanged;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final kind in HabitKind.values) ...[
          if (kind != HabitKind.values.first) const SizedBox(width: 10),
          Expanded(
            child: ChoiceButton(
              kind == HabitKind.build ? context.l.kindBuild : context.l.kindAvoid,
              on: kind == value,
              onTap: () => onChanged(kind),
            ),
          ),
        ],
      ],
    ),
  );
}

class NameField extends StatelessWidget {
  const NameField({super.key, required this.controller, this.error, this.onChanged});
  final TextEditingController controller;
  final String? error;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => LabelledField(
    label: context.l.name,
    controller: controller,
    hint: context.l.nameHint,
    error: error,
    limit: nameLimit,
    onChanged: onChanged,
  );
}

class LabelledField extends StatelessWidget {
  const LabelledField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    required this.limit,
    this.extra,
    this.error,
    this.onChanged,
  });
  final String label;
  final String? extra;
  final TextEditingController controller;
  final String hint;
  final int limit;
  final String? error;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: FieldLabel(label, extra: extra)),
      const SizedBox(height: 5),
      Semantics(
        label: extra == null ? label : '$label $extra',
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          maxLength: limit,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          style: text(18),
          decoration: InputDecoration(hintText: hint, errorText: error, counterText: ''),
        ),
      ),
    ],
  );
}

class DaysPicker extends StatelessWidget {
  const DaysPicker({super.key, required this.value, required this.onChanged, this.error = false});

  /// Bit 0 is Monday.
  final int value;
  final ValueChanged<int> onChanged;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final l = context.l;
    final count = countDays(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FieldLabel(l.repeat),
            Semantics(
              liveRegion: true,
              child: Text(
                count == 7
                    ? l.everyDay
                    : count == 0
                    ? l.pickADay
                    : l.daysAWeek(count),
                style: text(
                  16,
                  weight: error && count == 0 ? 700 : 400,
                  color: error && count == 0 ? Theme.of(context).colorScheme.error : c.inkMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 7; i++)
              Flexible(
                child: _DayButton(
                  letter: context.weekdayLetter(i),
                  name: context.weekdayLong(i),
                  on: value & (1 << i) != 0,
                  onTap: () => onChanged(value ^ (1 << i)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.letter,
    required this.name,
    required this.on,
    required this.onTap,
  });
  final String letter;
  final String name;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    return Semantics(
      label: name,
      checked: on,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: SizedBox(
          width: 49,
          height: 49,
          child: Center(
            child: Container(
              width: 45,
              height: 45,
              padding: const EdgeInsets.all(4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? c.primary : null,
                border: Border.all(color: on ? c.primary : c.edge, width: 1.5),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  letter,
                  style: text(17, weight: 600, color: on ? c.onPrimary : c.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The reminder time in large figures. Tapping it opens the clock.
class TimeButton extends StatelessWidget {
  const TimeButton({
    super.key,
    required this.minutes,
    required this.onChanged,
    this.large = false,
  });
  final int minutes;
  final ValueChanged<int> onChanged;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    return Semantics(
      label: context.l.reminderAt(context.clock(minutes)),
      button: true,
      excludeSemantics: true,
      onTap: () => _pick(context),
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: c.surfaceSoft,
          foregroundColor: c.ink,
          minimumSize: Size(48, large ? 56 : 48),
          padding: EdgeInsets.symmetric(horizontal: large ? 22 : 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(large ? 16 : 14)),
          textStyle: display(large ? 28 : 21),
        ),
        onPressed: () => _pick(context),
        child: Text(context.clock(minutes)),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final minutes = await pickTime(context, this.minutes);
    if (minutes != null) onChanged(minutes);
  }
}

Future<int?> pickTime(BuildContext context, int minutes) async {
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  );
  return time == null ? null : time.hour * 60 + time.minute;
}
