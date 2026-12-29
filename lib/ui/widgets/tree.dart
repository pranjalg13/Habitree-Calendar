import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/tree_shape.dart';
import '../theme.dart';
import 'icons.dart';

/// Draws a tree into a 1000 by 1000 box scaled to [size].
///
/// [newest] is how open the newest leaf is: 0 leaves it out and 1 is full size.
/// With [wind], every part is drawn where the wind has moved it.
void paintTree(
  Canvas canvas,
  double size,
  TreeShape tree,
  HbColors c, {
  double newest = 0,
  TreeWind? wind,
}) {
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
  double x(TreePoint p) => p.x + (wind?.sway(p.x, p.y) ?? 0);
  if (tree.stem case (:final points, :final width)) {
    canvas.drawPath(
      Path()
        ..moveTo(x(points[0]), points[0].y)
        ..cubicTo(x(points[1]), points[1].y, x(points[2]), points[2].y, x(points[3]), points[3].y),
      wood..strokeWidth = width,
    );
  }
  for (final limb in tree.limbs) {
    canvas.drawLine(
      Offset(x(limb.from), limb.from.y),
      Offset(x(limb.to), limb.to.y),
      wood..strokeWidth = limb.width,
    );
  }
  // One path for each tone keeps a full tree to four draws.
  for (var tone = 0; tone < 4; tone++) {
    final path = Path();
    for (var i = 0; i < tree.leaves.length - 1; i++) {
      if (tree.leaves[i].tone == tone) _addLeaf(path, tree.leaves[i], wind, i);
    }
    canvas.drawPath(path, Paint()..color = c.leaves[tone]);
  }
  if (newest > 0) {
    final leaf = tree.leaves.last;
    final path = Path();
    _addLeaf(path, leaf, wind, tree.leaves.length - 1);
    final middle = path.getBounds().center;
    canvas
      ..translate(middle.dx, middle.dy)
      ..scale(newest)
      ..translate(-middle.dx, -middle.dy)
      ..drawPath(path, Paint()..color = c.newLeaf);
  }
  canvas.restore();
}

/// Where the wind has moved the parts of a tree, in the tree's own 1000 by 1000 box.
abstract interface class TreeWind {
  /// How far sideways a point has gone.
  double sway(double x, double y);

  /// How far leaf number [i] has turned.
  double turn(Leaf leaf, int i);

  /// How much larger than usual a leaf is.
  double swell(Leaf leaf);
}

void _addLeaf(Path path, Leaf leaf, TreeWind? wind, int i) => wind == null
    ? addLeaf(path, leaf.base.x, leaf.base.y, leaf.angle, leaf.length, leaf.breadth)
    : addLeaf(
        path,
        leaf.base.x + wind.sway(leaf.base.x, leaf.base.y),
        leaf.base.y,
        leaf.angle + wind.turn(leaf, i),
        leaf.length * wind.swell(leaf),
        leaf.breadth,
      );

/// Adds a leaf that hangs from [x], [y] to [path].
void addLeaf(Path path, double x, double y, double angle, double length, double w) {
  final cos = math.cos(angle), sin = math.sin(angle);
  Offset at(double along, double across) =>
      Offset(x + length * (along * cos - across * sin), y + length * (along * sin + across * cos));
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
) => paintTree(canvas, size, newest > 0 ? shape : allGreen(shape, leaves), colors, newest: newest);

/// [shape] in a form that [paintTree] draws with exactly [leaves] green leaves.
TreeShape allGreen(TreeShape shape, int leaves) =>
    shape.leaves.length > leaves || shape.leaves.isEmpty
    ? shape
    // Every leaf counts and none is new, so the last one is an ordinary green leaf.
    : TreeShape(stem: shape.stem, limbs: shape.limbs, leaves: [...shape.leaves, shape.leaves.last]);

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
      child: CustomPaint(painter: ScenePainter(hill, sun, sunRadius, context.hb), child: child),
    ),
  );
}

/// Draws a [Scene].
class ScenePainter extends CustomPainter {
  const ScenePainter(this.hill, this.sun, this.sunRadius, this.c);
  final double hill;
  final Offset sun;
  final double sunRadius;
  final HbColors c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = c.sky);
    paintSun(canvas, size, sun, sunRadius, c);
    paintHills(canvas, size, hill, c);
  }

  static void paintSun(Canvas canvas, Size size, Offset sun, double radius, HbColors c) =>
      canvas.drawCircle(
        Offset(sun.dx < 0 ? size.width + sun.dx : sun.dx, sun.dy),
        radius,
        Paint()..color = c.sun,
      );

  static void paintHills(Canvas canvas, Size size, double hill, HbColors c) {
    final w = size.width, h = size.height;
    canvas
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
  bool shouldRepaint(ScenePainter old) =>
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
