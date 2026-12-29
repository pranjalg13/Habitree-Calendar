import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../domain/ledger.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/day_mark.dart';
import '../widgets/tree.dart';

/// Shown once, the first time the app is opened after a day that was not complete.
class WelcomeBackScreen extends StatelessWidget {
  const WelcomeBackScreen({super.key, required this.welcome});
  final Welcome welcome;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ledger = app.ledger;
    final l = context.l;
    final c = context.hb;
    // Leaves as they stood this morning, before anything ticked today.
    final left = ledger.points - ledger.todayRecord.change;
    final last = welcome.last;
    final onlyYesterday = welcome.missedDays == 1 && last.day == app.today.previous;
    final shielded = last.status == DayStatus.shielded;
    final fell = welcome.leavesFallen > 0;

    final (String title, String body, String more, String button) = switch (null) {
      _ when !onlyYesterday => (
        l.awayTitle,
        l.awayBody(welcome.leavesFallen, left),
        welcome.shieldsUsed > 0 ? l.awayShields(welcome.shieldsUsed) : '',
        l.startToday,
      ),
      _ when shielded => (
        l.shieldTitle,
        l.shieldBody(ledger.streak),
        l.shieldLeft(ledger.shields, ledger.rules.shieldDays),
        l.goToToday,
      ),
      _ when last.done.isNotEmpty => (
        l.missPartialTitle(last.done.length, last.scheduled.length),
        fell ? l.missPartialBody(left) : l.missNoLeafBody,
        l.newStreak(ledger.longestStreak),
        l.startToday,
      ),
      _ => (
        l.missTitle,
        fell ? l.missBody(left) : l.missNoLeafBody,
        l.newStreak(ledger.longestStreak),
        l.startToday,
      ),
    };

    final height = (MediaQuery.sizeOf(context).height * 492 / 844).clamp(260.0, 620.0);
    final size = height * 390 / 492;
    return Scaffold(
      body: SafeArea(
        top: false,
        child: FillScroll(
          bottom: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: HbButton(button, onPressed: app.dismissWelcome),
            ),
          ],
          children: [
            Scene(
              height: height,
              hill: height * .305,
              sun: Offset(78, height * .211),
              sunRadius: 30,
              child: Stack(
                children: [
                  Positioned(
                    top: height * 62 / 492,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: SizedBox.square(
                        dimension: size,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            StillTree(leaves: left, size: size),
                            if (fell && !shielded)
                              Positioned(
                                left: size * 274 / 390,
                                top: size * 366 / 390,
                                child: FallenLeaf(size: size * 44 / 390),
                              ),
                            if (shielded)
                              Positioned(
                                left: size * 274 / 390,
                                top: size * 310 / 390,
                                child: DayMark(DayStatus.shielded, size: size * 76 / 390),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    top: MediaQuery.paddingOf(context).top + 14,
                    child: Text(context.longDay(app.today), style: text(16, weight: 500)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: display(29, weight: 700, height: 1.15)),
                  ),
                  const SizedBox(height: 8),
                  Text(body, style: text(18, height: 1.42)),
                  if (more.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(more, style: text(16, height: 1.42, color: c.inkMuted)),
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
