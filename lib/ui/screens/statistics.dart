import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/day.dart';
import '../../domain/ledger.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/day_mark.dart';
import '../widgets/icons.dart';
import 'growth.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ledger = context.app.ledger;
    final c = context.hb;
    final l = context.l;
    final month = ledger.today.firstOfMonth;
    final events = ledger.shieldEvents.reversed.take(3);
    return SafeArea(
      bottom: false,
      child: FillScroll(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          TabTitle(l.tabStatistics),
          const SizedBox(height: 10),
          MergeSemantics(
            child: Row(
              children: [
                Text(
                  '${ledger.streak}',
                  style: display(84, weight: 700, height: .95, color: c.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.daysInARow, style: text(17, weight: 700, height: 1.35)),
                      Text(
                        l.longestStreak(ledger.longestStreak),
                        style: text(17, height: 1.35, color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          _Row(l.completionRate, ledger.completionRate == null ? '–' : '${ledger.completionRate}%'),
          _Row(l.successfulDays, l.xOfY(ledger.successfulDays, ledger.scheduledDays)),
          _Row(l.leavesOnTree, l.xOfY(ledger.points, ledger.rules.matureAt)),
          const SizedBox(height: 16),
          SectionTitle(l.completeDaysByMonth),
          const SizedBox(height: 4),
          MonthBars(ledger: ledger),
          const SizedBox(height: 4),
          Row(
            children: [
              const DayMark(DayStatus.shielded, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.reachLine(ledger.rules.shieldDays),
                  style: text(14, height: 1.45, color: c.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SectionTitle(l.shieldsTitle),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: c.primary,
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  textStyle: text(16, weight: 700),
                ),
                onPressed: () => open(context, const GrowthScreen()),
                child: Text(l.howTheyWork),
              ),
            ],
          ),
          if (ledger.shieldOnTheWay)
            _Event(
              HbIcon('check', size: 20, stroke: 2.6, color: c.primary),
              l.shieldOnTheWay(context.monthName(month)),
              l.arrives(context.shortDay(month.firstOfNextMonth)),
            )
          else if (ledger.shields < ledger.rules.maxShields)
            _Event(
              const DayMark(DayStatus.open, size: 20),
              l.shieldProgress(
                ledger.completeByMonth[month.monthKey] ?? 0,
                ledger.rules.shieldDays,
              ),
              '',
            ),
          for (final e in events)
            _Event(
              const DayMark(DayStatus.shielded, size: 20),
              e.kind == ShieldEventKind.used ? l.shieldUsed : l.shieldEarned,
              context.shortDay(e.day),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.hb.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(label, style: text(17))),
          const SizedBox(width: 12),
          Text(value, style: display(21)),
        ],
      ),
    ),
  );
}

class _Event extends StatelessWidget {
  const _Event(this.icon, this.label, this.when);
  final Widget icon;
  final String label;
  final String when;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          const SizedBox(width: 8),
          Text(when, style: text(16, color: context.hb.inkMuted)),
        ],
      ),
    ),
  );
}

/// Complete days in each of the last six months, with a line at the shield goal.
class MonthBars extends StatelessWidget {
  const MonthBars({super.key, required this.ledger});
  final Ledger ledger;

  static const _unit = 5.2;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final now = ledger.today;
    final months = [for (var i = 5; i >= 0; i--) Day.ymd(now.year, now.month - i, 1)];
    return Column(
      children: [
        SizedBox(
          height: 156,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [for (final m in months) Expanded(child: _bar(context, m))],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: ledger.rules.shieldDays * _unit,
                child: ExcludeSemantics(
                  child: CustomPaint(size: const Size(0, 2), painter: _Dashes(c.shield)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final m in months)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      context.monthShort(m),
                      style: text(14, height: 1.45, color: c.inkMuted),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bar(BuildContext context, Day month) {
    final c = context.hb;
    final count = ledger.completeByMonth[month.monthKey] ?? 0;
    final height = count * _unit;
    final inside = height >= 30;
    final number = SizedBox(
      height: 24,
      child: FittedBox(
        child: Text(
          '$count',
          style: text(16, weight: 700, height: 1.2, color: inside ? c.onPrimary : c.ink),
        ),
      ),
    );
    return Semantics(
      label: context.l.monthBar(context.monthName(month), count),
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (!inside) number,
          Container(
            width: 34,
            height: math.max(height, 2),
            alignment: Alignment.bottomCenter,
            padding: EdgeInsets.only(bottom: inside ? 4 : 0),
            decoration: BoxDecoration(
              color: count == 0 ? c.line : c.primary,
              borderRadius: BorderRadius.vertical(top: Radius.circular(count == 0 ? 0 : 4)),
            ),
            child: inside ? number : null,
          ),
        ],
      ),
    );
  }
}

class _Dashes extends CustomPainter {
  const _Dashes(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 1), Offset(math.min(x + 5, size.width), 1), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
