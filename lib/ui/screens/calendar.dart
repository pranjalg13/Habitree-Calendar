import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../domain/day.dart';
import '../../domain/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/day_mark.dart';
import '../widgets/icons.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.initialDay});
  final Day? initialDay;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  /// The chosen date, or null to follow today, also past midnight.
  late Day? _chosen = widget.initialDay;

  void _showMonth(Day first, AppController app) {
    final today = app.today;
    setState(() {
      if (first.monthKey == today.monthKey) {
        _chosen = null;
      } else {
        _chosen = first < today ? first.firstOfNextMonth.previous : first;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = context.hb;
    final today = app.today;
    final day = _chosen ?? today;
    final month = day.firstOfMonth;
    final firstMonth = (app.plan.firstDay ?? today).firstOfMonth;
    final lastMonth = Day.ymd(today.year, today.month + 12, 1);

    final cells = <Widget>[
      for (var i = 0; i < month.weekday; i++) const Expanded(child: SizedBox()),
      for (var d = month; d < month.firstOfNextMonth; d = d.next)
        Expanded(
          child: _Cell(
            day: d,
            info: DayInfo.of(app, d),
            today: d == today,
            selected: d == day,
            onTap: () => setState(() => _chosen = d == today ? null : d),
          ),
        ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const Expanded(child: SizedBox()));
    }

    // The details color runs on to the bottom of the screen.
    return Container(
      color: c.surfaceSoft,
      constraints: const BoxConstraints.expand(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: c.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
                      child: _header(context, app, month, firstMonth, lastMonth),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(13, 4, 13, 0),
                        child: Column(
                          children: [
                            ExcludeSemantics(
                              child: Row(
                                children: [
                                  for (var i = 0; i < 7; i++)
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          context.weekdayShort(i),
                                          style: text(
                                            13,
                                            weight: 600,
                                            height: 1.45,
                                            color: c.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            for (var i = 0; i < cells.length; i += 7)
                              Row(children: cells.sublist(i, i + 7)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 600),
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 3,
                        children: [
                          for (final s in DayStatus.values)
                            if (s != DayStatus.open)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DayMark(s, size: 20),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      context.statusName(s),
                                      style: text(14, height: 1.45, color: c.inkMuted),
                                    ),
                                  ),
                                ],
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _Details(day: day, info: DayInfo.of(app, day)),
          ],
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    AppController app,
    Day month,
    Day firstMonth,
    Day lastMonth,
  ) {
    final l = context.l;
    final title = Semantics(
      header: true,
      liveRegion: true,
      child: Text(context.monthYear(month), style: display(28, weight: 700)),
    );
    final controls = [
      TextButton(
        style: TextButton.styleFrom(
          foregroundColor: context.hb.primary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          textStyle: text(16, weight: 700),
        ),
        onPressed: () => setState(() => _chosen = null),
        child: Text(l.tabToday),
      ),
      HbIconButton(
        'back',
        label: l.previousMonth,
        onPressed: month <= firstMonth ? null : () => _showMonth(month.previous.firstOfMonth, app),
      ),
      HbIconButton(
        'forward',
        label: l.nextMonth,
        onPressed: month >= lastMonth ? null : () => _showMonth(month.firstOfNextMonth, app),
      ),
    ];
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          Row(mainAxisAlignment: MainAxisAlignment.end, children: controls),
        ],
      );
    }
    return Row(
      children: [
        // Long month names shrink a little, so the calendar never moves down a line.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: title,
          ),
        ),
        ...controls,
      ],
    );
  }
}

/// What the calendar shows for one date, past, present or future.
class DayInfo {
  const DayInfo(this.status, this.words, this.scheduled, this.done);

  factory DayInfo.of(AppController app, Day day) => switch (app.ledger.days[day]) {
    final record? => DayInfo(
      record.status,
      (l) {
        return switch (record.status) {
          DayStatus.complete => record.change > 0 ? l.dayComplete : l.dayCompleteMature,
          DayStatus.partial => record.change < 0 ? l.dayPartial : l.dayMissedNoLeaf,
          DayStatus.missed => record.change < 0 ? l.dayMissed : l.dayMissedNoLeaf,
          DayStatus.shielded => l.dayShielded,
          DayStatus.rest => l.dayRest,
          DayStatus.open => l.dayOpen,
        };
      },
      record.scheduled,
      record.done,
    ),
    null when day <= app.today => DayInfo(null, (l) => l.dayBeforeStart, const [], const {}),
    null => () {
      final scheduled = app.plan.scheduledOn(day);
      final rest = scheduled.isEmpty && app.activeHabits.isNotEmpty;
      return DayInfo(null, (l) => rest ? l.dayRest : l.dayFuture, scheduled, const {});
    }(),
  };

  /// Null for dates with nothing to mark.
  final DayStatus? status;
  final String Function(L10n l) words;
  final List<String> scheduled;
  final Set<String> done;
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.day,
    required this.info,
    required this.today,
    required this.selected,
    required this.onTap,
  });
  final Day day;
  final DayInfo info;
  final bool today;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${context.longDay(day)}. ${info.words(context.l)}',
    excludeSemantics: true,
    onTap: onTap,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        height: 60,
        padding: const EdgeInsets.only(top: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(width: 2, color: selected ? context.hb.ink : Colors.transparent),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 20,
              child: FittedBox(
                child: Text(
                  '${day.dayOfMonth}',
                  style: text(14, weight: today ? 700 : 500, height: 20 / 14),
                ),
              ),
            ),
            if (info.status != null) DayMark(info.status!, size: 28),
          ],
        ),
      ),
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.day, required this.info});
  final Day day;
  final DayInfo info;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = context.hb;
    final l = context.l;
    return ColoredBox(
      color: c.surfaceSoft,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(context.longDay(day), size: 20),
                  const SizedBox(height: 2),
                  Text(info.words(l), style: text(16, height: 1.45, color: c.inkMuted)),
                  const SizedBox(height: 8),
                  for (final id in info.scheduled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: MergeSemantics(
                        child: Row(
                          children: [
                            if (info.done.contains(id))
                              HbIcon(
                                'check',
                                size: 20,
                                stroke: 2.6,
                                color: c.primary,
                                label: l.done,
                              )
                            else
                              Semantics(
                                label: day <= app.today ? l.notDone : null,
                                child: SizedBox.square(
                                  dimension: 20,
                                  child: Center(
                                    child: Container(
                                      width: 13.5,
                                      height: 13.5,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: c.edge, width: 1.7),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                app.habit(id)!.name,
                                style: text(16, weight: 500, height: 1.25),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
