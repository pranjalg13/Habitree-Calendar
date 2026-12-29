import 'package:material_ui/material_ui.dart';

import '../../domain/ledger.dart';
import '../../domain/rules.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/day_mark.dart';
import '../widgets/tree.dart';

class GrowthScreen extends StatelessWidget {
  const GrowthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ledger = context.app.ledger;
    final rules = ledger.rules;
    final c = context.hb;
    final l = context.l;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(l.growthTitle),
              for (final stage in Stage.values)
                _Rung(stage: stage, rules: rules, points: ledger.points),
              const SizedBox(height: 14),
              ColoredBox(
                color: c.surfaceSoft,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    18,
                    22,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 13,
                    children: [
                      SectionTitle(l.whatEachDayDoes, size: 20),
                      _Rule(DayStatus.complete, l.ruleCompleteTitle, l.ruleCompleteBody),
                      _Rule(DayStatus.missed, l.ruleMissedTitle, l.ruleMissedBody),
                      _Rule(DayStatus.shielded, l.ruleShieldTitle, l.ruleShieldBody),
                      _Rule(DayStatus.rest, l.ruleRestTitle, l.ruleRestBody),
                      Text.rich(
                        TextSpan(
                          text: '${l.earningShields} ',
                          style: text(16, weight: 700, height: 1.38),
                          children: [
                            TextSpan(
                              text: l.earningShieldsBody(rules.shieldDays, rules.maxShields),
                              style: text(16, height: 1.38, color: c.inkMuted),
                            ),
                          ],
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
    );
  }
}

class _Rung extends StatelessWidget {
  const _Rung({required this.stage, required this.rules, required this.points});
  final Stage stage;
  final Rules rules;
  final int points;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final l = context.l;
    final here = rules.stageFor(points) == stage;
    final from = rules.startOf(stage);
    final range = stage == Stage.seed
        ? l.leavesCount(0)
        : stage == Stage.matureTree
        ? '$from'
        : l.leavesRange(from, rules.startOf(Stage.values[stage.index + 1]) - 1);
    final sample = switch (stage) {
      Stage.seed => 0,
      Stage.sprout => 6,
      Stage.seedling => 34,
      Stage.sapling => 120,
      Stage.youngTree => 230,
      Stage.matureTree => 365,
    };
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: here ? c.primarySoft : null,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            StillTree(leaves: sample, size: 56),
            const SizedBox(width: 14),
            Expanded(child: Text(context.stageName(stage), style: display(18))),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                here ? l.youAreHere(points) : range,
                textAlign: TextAlign.end,
                style: text(16, weight: here ? 600 : 400, color: here ? c.ink : c.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.status, this.title, this.body);
  final DayStatus status;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayMark(status, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text(16, weight: 700, height: 1.38)),
              Text(body, style: text(16, height: 1.38, color: context.hb.inkMuted)),
            ],
          ),
        ),
      ],
    ),
  );
}
