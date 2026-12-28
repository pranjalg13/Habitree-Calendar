import 'package:material_ui/material_ui.dart';

import '../../domain/ledger.dart';
import '../theme.dart';
import 'icons.dart';

/// The sign for a kind of day. Each has its own shape, so none depends on color.
class DayMark extends StatelessWidget {
  const DayMark(this.status, {super.key, this.size = 26});
  final DayStatus status;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _MarkPainter(status, context.hb)),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.status, this.c);
  final DayStatus status;
  final HbColors c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    const middle = Offset(12, 12);
    Paint line(Color color, [double width = 2]) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Paint fill(Color color) => Paint()..color = color;
    switch (status) {
      case DayStatus.complete:
        canvas.drawPath(svgPath(leafPath), fill(c.primary));
        canvas.drawPath(svgPath('M8.5 12.5l2.5 2.5 4.5-5'), line(c.onPrimary));
      case DayStatus.partial:
        canvas.drawCircle(middle, 8, line(c.partial));
        canvas.drawPath(svgPath('M12 4a8 8 0 0 1 0 16z'), fill(c.partial));
      case DayStatus.missed:
        final ring = Path()..addOval(Rect.fromCircle(center: middle, radius: 8));
        for (final metric in ring.computeMetrics()) {
          for (var at = 0.0; at < metric.length; at += 5.7) {
            canvas.drawPath(metric.extractPath(at, at + 2.5), line(c.edge));
          }
        }
      case DayStatus.shielded:
        canvas.drawPath(svgPath(shieldPath), fill(c.shield));
        canvas.drawPath(svgPath('M12 8v7M8.5 11.5h7'), line(c.onShield));
      case DayStatus.rest:
        canvas.drawLine(const Offset(7, 12), const Offset(17, 12), line(c.edge, 2.5));
      case DayStatus.open:
        canvas.drawCircle(middle, 8, line(c.primary));
        canvas.drawCircle(middle, 2.5, fill(c.primary));
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.status != status || old.c != c;
}

/// A row of small leaves, filled for each habit done.
class LeafPips extends StatelessWidget {
  const LeafPips({super.key, required this.done, required this.total, this.size = 19});
  final int done;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      spacing: 1,
      children: [
        for (var i = 0; i < total; i++)
          CustomPaint(
            size: Size.square(size),
            painter: _PipPainter(
              i < done ? context.hb.primary : context.hb.edge,
              filled: i < done,
            ),
          ),
      ],
    ),
  );
}

class _PipPainter extends CustomPainter {
  const _PipPainter(this.color, {required this.filled});
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = svgPath(leafPath);
    if (filled) canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_PipPainter old) => old.color != color || old.filled != filled;
}
