import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/tree_shape.dart';
import '../theme.dart';
import 'icons.dart';

/// Draws a tree into a 1000 by 1000 box scaled to [size].
///
/// [newest] is how open the newest leaf is: 0 leaves it out and 1 is full size.
void paintTree(Canvas canvas, double size, TreeShape tree, HbColors c, {double newest = 0}) {
  canvas.save();
  canvas.scale(size / 1000);
  if (tree.leaves.isEmpty) {
    _paintSeed(canvas, c);
    canvas.restore();
    return;
  }
  final wood = Paint()
    ..color = c.wood
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  if (tree.stem case (:final points, :final width)) {
    canvas.drawPath(
      Path()
        ..moveTo(points[0].x, points[0].y)
        ..cubicTo(
          points[1].x, points[1].y, points[2].x, points[2].y, points[3].x, points[3].y,
        ),
      wood..strokeWidth = width,
    );
  }
  for (final limb in tree.limbs) {
    canvas.drawLine(
      Offset(limb.from.x, limb.from.y),
      Offset(limb.to.x, limb.to.y),
      wood..strokeWidth = limb.width,
    );
  }
  // One path for each tone keeps a full tree to four draws.
  for (var tone = 0; tone < 4; tone++) {
    final path = Path();
    for (var i = 0; i < tree.leaves.length - 1; i++) {
      if (tree.leaves[i].tone == tone) _addLeaf(path, tree.leaves[i]);
    }
    canvas.drawPath(path, Paint()..color = c.leaves[tone]);
  }
  if (newest > 0) {
    final leaf = tree.leaves.last;
    final path = Path();
    _addLeaf(path, leaf);
    final middle = path.getBounds().center;
    canvas
      ..translate(middle.dx, middle.dy)
      ..scale(newest)
      ..translate(-middle.dx, -middle.dy)
      ..drawPath(path, Paint()..color = c.newLeaf);
  }
  canvas.restore();
}

void _addLeaf(Path path, Leaf leaf) {
  final cos = math.cos(leaf.angle), sin = math.sin(leaf.angle);
  Offset at(double along, double across) => Offset(
    leaf.base.x + leaf.length * (along * cos - across * sin),
    leaf.base.y + leaf.length * (along * sin + across * cos),
  );
  final w = leaf.breadth;
  final base = at(0, 0), tip = at(1, 0);
  final a = at(.18, -w), b = at(.68, -w), d = at(.68, w), e = at(.18, w);
  path
    ..moveTo(base.dx, base.dy)
    ..cubicTo(a.dx, a.dy, b.dx, b.dy, tip.dx, tip.dy)
    ..cubicTo(d.dx, d.dy, e.dx, e.dy, base.dx, base.dy)
    ..close();
}

void _paintSeed(Canvas canvas, HbColors c) {
  canvas
    ..drawPath(
      svgPath('M430 930C370 850 400 730 545 660C640 760 640 880 570 940z'),
      Paint()..color = const Color(0xFFB9824F),
    )
    ..drawPath(
      svgPath('M470 900C440 830 460 770 530 715'),
      Paint()
        ..color = const Color(0xFFE2B98A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    )
    ..drawPath(
      svgPath('M300 965C340 885 430 890 500 895C590 885 670 890 710 965z'),
      Paint()..color = c.wood,
    );
}

/// The person's tree. When [grownToday] turns true, the newest leaf opens in gold.
class TreeView extends StatefulWidget {
  const TreeView({
    super.key,
    required this.leaves,
    required this.size,
    this.grownToday = false,
    this.label,
  });

  /// Growth points, today's included.
  final int leaves;
  final double size;
  final bool grownToday;
  final String? label;

  /// The shape to draw. Before today's leaf opens, the tree already leaves room for it,
  /// so nothing else moves when it does.
  static TreeShape shapeFor(int leaves, {required bool grownToday}) {
    if (grownToday || leaves <= 0 || leaves == TreeShape.sproutLeaves || leaves >= 365) {
      return TreeShape.withLeaves(leaves);
    }
    return TreeShape.withLeaves(leaves + 1);
  }

  @override
  State<TreeView> createState() => _TreeViewState();
}

class _TreeViewState extends State<TreeView> with SingleTickerProviderStateMixin {
  late final _leaf = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );

  @override
  void didUpdateWidget(TreeView old) {
    super.didUpdateWidget(old);
    if (widget.grownToday && !old.grownToday) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _leaf.value = 1;
      } else {
        _leaf.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _leaf.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paint = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _TreePainter(
          leaves: widget.leaves,
          grownToday: widget.grownToday,
          colors: context.hb,
          opening: CurvedAnimation(parent: _leaf, curve: const Cubic(.2, .8, .3, 1)),
        ),
      ),
    );
    return widget.label == null
        ? ExcludeSemantics(child: paint)
        : Semantics(label: widget.label, image: true, child: paint);
  }
}

class _TreePainter extends CustomPainter {
  _TreePainter({
    required this.leaves,
    required this.grownToday,
    required this.colors,
    required this.opening,
  }) : super(repaint: opening);

  final int leaves;
  final bool grownToday;
  final HbColors colors;
  final Animation<double> opening;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = TreeView.shapeFor(leaves, grownToday: grownToday);
    paintTreeWithCount(canvas, size.width, shape, colors, leaves, grownToday ? opening.value : 0);
  }

  @override
  bool shouldRepaint(_TreePainter old) =>
      old.leaves != leaves || old.grownToday != grownToday || old.colors != colors;
}

/// Draws [shape] with exactly [leaves] of its leaves showing.
void paintTreeWithCount(
  Canvas canvas,
  double size,
  TreeShape shape,
  HbColors colors,
  int leaves,
  double newest,
) {
  final hasRoom = shape.leaves.length > leaves;
  if (newest > 0 || hasRoom || shape.leaves.isEmpty) {
    paintTree(canvas, size, shape, colors, newest: newest);
  } else {
    // Every leaf counts and none is new, so the last one is an ordinary green leaf.
    paintTree(
      canvas,
      size,
      TreeShape(
        stem: shape.stem,
        limbs: shape.limbs,
        leaves: [...shape.leaves, shape.leaves.last],
      ),
      colors,
    );
  }
}

/// Flat sky, sun and two hills.
class Scene extends StatelessWidget {
  const Scene({
    super.key,
    required this.height,
    required this.hill,
    required this.sun,
    required this.sunRadius,
    this.child,
  });

  final double height;
  final double hill;

  /// Measured from the left, or from the right edge when x is negative.
  final Offset sun;
  final double sunRadius;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: ClipRect(
      child: CustomPaint(
        painter: _ScenePainter(hill, sun, sunRadius, context.hb),
        child: child,
      ),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.hill, this.sun, this.sunRadius, this.c);
  final double hill;
  final Offset sun;
  final double sunRadius;
  final HbColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = c.sky)
      ..drawCircle(
        Offset(sun.dx < 0 ? w + sun.dx : sun.dx, sun.dy),
        sunRadius,
        Paint()..color = c.sun,
      )
      ..drawPath(
        Path()
          ..moveTo(0, h - hill * .62)
          ..cubicTo(w * .28, h - hill * 1.25, w * .6, h - hill * .95, w, h - hill * .5)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()..color = c.hillFar,
      )
      ..drawPath(
        Path()
          ..moveTo(0, h - hill * .28)
          ..cubicTo(w * .3, h - hill * .3, w * .52, h - hill * .85, w, h - hill * .72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()..color = c.hill,
      );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.hill != hill || old.sun != sun || old.sunRadius != sunRadius || old.c != c;
}

/// A tree that never changes, for examples and comparisons.
class StillTree extends StatelessWidget {
  const StillTree({super.key, required this.leaves, required this.size, this.newLeaf = false});
  final int leaves;
  final double size;

  /// Shows the newest leaf in gold.
  final bool newLeaf;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _StillPainter(leaves, newLeaf, context.hb),
      ),
    ),
  );
}

class _StillPainter extends CustomPainter {
  const _StillPainter(this.leaves, this.newLeaf, this.colors);
  final int leaves;
  final bool newLeaf;
  final HbColors colors;

  @override
  void paint(Canvas canvas, Size size) => paintTreeWithCount(
    canvas,
    size.width,
    TreeShape.withLeaves(leaves),
    colors,
    leaves,
    newLeaf ? 1 : 0,
  );

  @override
  bool shouldRepaint(_StillPainter old) =>
      old.leaves != leaves || old.newLeaf != newLeaf || old.colors != colors;
}

/// One fallen leaf, lying on its side.
class FallenLeaf extends StatelessWidget {
  const FallenLeaf({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: 68 * math.pi / 180,
      child: CustomPaint(size: Size.square(size), painter: _LeafPainter(context.hb.newLeaf)),
    ),
  );
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(svgPath(leafPath), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LeafPainter old) => old.color != color;
}
