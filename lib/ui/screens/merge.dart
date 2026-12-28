import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../domain/ledger.dart';
import '../../domain/models.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/tree.dart';

enum MergeSource { cloud, file }

/// 120 leaves, 5 habits
String treeSummary(BuildContext context, Snapshot data) {
  final ledger = Ledger.build(data, context.app.today, rules: context.app.rules);
  return context.l.mergeSummary(ledger.points, data.habits.where((h) => !h.deleted).length);
}

/// Shows two trees side by side and returns the [KeepChoice], or null if the person
/// goes back. Changes nothing itself.
class MergeScreen extends StatefulWidget {
  const MergeScreen({super.key, required this.incoming, required this.source});
  final Snapshot incoming;
  final MergeSource source;

  @override
  State<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends State<MergeScreen> {
  var _choice = KeepChoice.combine;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final l = context.l;
    final cloud = widget.source == MergeSource.cloud;
    final mine = app.ledger.points;
    final theirs = Ledger.build(widget.incoming, app.today, rules: app.rules).points;
    final options = {
      KeepChoice.combine: (
        l.combineBoth,
        l.combineBothBody(app.combinedPoints(widget.incoming)),
      ),
      KeepChoice.phone: (
        l.useThisPhone,
        cloud ? l.useThisPhoneCloud(mine) : l.useThisPhoneFile,
      ),
      KeepChoice.backup: (l.useBackup, l.useBackupBody(theirs)),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(l.mergeTitle),
            Expanded(
              child: FillScroll(
                padding: const EdgeInsets.fromLTRB(22, 2, 22, 22),
                bottom: [
                  HbButton(
                    options[_choice]!.$1,
                    onPressed: () => Navigator.pop(context, _choice),
                  ),
                ],
                children: [
                  Text(
                    cloud ? l.mergeBodyCloud : l.mergeBodyFile,
                    style: text(17, height: 1.42, color: context.hb.inkMuted),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _Side(l.thisPhone, app.data, mine)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _Side(
                          cloud ? l.googleBackup : l.backupFile,
                          widget.incoming,
                          theirs,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final MapEntry(key: choice, value: (title, body)) in options.entries)
                    _Option(
                      title: title,
                      body: body,
                      on: choice == _choice,
                      onTap: () => setState(() => _choice = choice),
                    ),
                  const SizedBox(height: 7),
                  Text(
                    l.mergeSafety,
                    style: text(15, color: context.hb.inkMuted),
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

class _Side extends StatelessWidget {
  const _Side(this.title, this.data, this.points);
  final String title;
  final Snapshot data;
  final int points;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final last = lastUsed(data);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Container(
              height: 150,
              color: c.sky,
              child: Stack(
                children: [
                  Positioned(left: 0, right: 0, bottom: 0, height: 26, child: ColoredBox(color: c.hill)),
                  Positioned.fill(
                    top: 3,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: StillTree(leaves: points, size: 138),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(title, style: display(19, height: 1.25)),
          Text(treeSummary(context, data), style: text(15, color: c.inkMuted)),
          if (last != null)
            Text(
              context.l.lastRecordDate(context.fullDay(last)),
              style: text(15, color: c.inkMuted),
            ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.title,
    required this.body,
    required this.on,
    required this.onTap,
  });
  final String title;
  final String body;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: MergeSemantics(
        child: Semantics(
          checked: on,
          inMutuallyExclusiveGroup: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: on ? c.primarySoft : null,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: on ? c.primary : c.line, width: 2),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.only(top: 1),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: on ? c.primary : c.edge, width: 2),
                    ),
                    child: on
                        ? DecoratedBox(
                            decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text(17, weight: 700, height: 1.36)),
                        Text(
                          body,
                          style: text(15, height: 1.36, color: on ? c.ink : c.inkMuted),
                        ),
                      ],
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
