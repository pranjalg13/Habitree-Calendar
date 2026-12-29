import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/tree_shape.dart';
import '../../services/sounds.dart';
import '../scope.dart';
import '../theme.dart';
import 'tree.dart';

const _turn = math.pi * 2;

/// The scene at the top of Today: the person's tree on its hill, moving in the wind with
/// birds around it, or fireflies in the dark theme.
///
/// Without [moves] it is the same picture, standing still.
class LivingTree extends StatefulWidget {
  const LivingTree({
    super.key,
    required this.leaves,
    required this.done,
    required this.stage,
    required this.grownToday,
    required this.moves,
    required this.leafFell,
    required this.treeLeft,
    required this.treeBottom,
    required this.treeSize,
    required this.label,
    required this.onTap,
  });

  /// Growth points, today's included.
  final int leaves;

  /// How many of today's habits are done. The tree stirs when this goes up.
  final int done;

  /// The number of the stage. A new one gets a larger celebration.
  final int stage;
  final bool grownToday;
  final bool moves;

  /// Lets one leaf fall when the scene first appears.
  final bool leafFell;
  final double treeLeft, treeBottom, treeSize;
  final String label;
  final VoidCallback onTap;

  static const double hill = 112;
  static const sun = Offset(-58, 58);
  static const double sunRadius = 26;

  @override
  State<LivingTree> createState() => _LivingTreeState();
}

class _LivingTreeState extends State<LivingTree> with SingleTickerProviderStateMixin {
  final _wind = _Wind();
  late final Ticker _ticker = createTicker(_wind.advance);
  late TreeShape _shape;

  @override
  void initState() {
    super.initState();
    _measure();
    if (widget.leafFell) _wind.drop(TreeShape.withLeaves(widget.leaves));
    if (widget.moves) _ticker.start();
  }

  void _measure() {
    final shape = TreeView.shapeFor(widget.leaves, grownToday: widget.grownToday);
    _shape = widget.grownToday ? shape : allGreen(shape, widget.leaves);
  }

  @override
  void didUpdateWidget(LivingTree old) {
    super.didUpdateWidget(old);
    if (widget.leaves != old.leaves || widget.grownToday != old.grownToday) _measure();
    if (widget.moves != old.moves) {
      _wind.restart();
      widget.moves ? _ticker.start() : _ticker.stop();
    }
    if (!widget.moves) return;
    if (widget.done > old.done) _wind.gust(.45);
    if (widget.grownToday && !old.grownToday) {
      _wind.open(_shape.leaves.last, newStage: widget.stage != old.stage);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _wind.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tree = Positioned(
      left: widget.treeLeft,
      bottom: widget.treeBottom,
      child: GestureDetector(
        // Only play, so a screen reader is not told of it.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (widget.moves) _wind.gust(1);
          widget.onTap();
        },
        child: widget.moves
            ? Semantics(
                label: widget.label,
                image: true,
                child: SizedBox.square(dimension: widget.treeSize),
              )
            : TreeView(
                leaves: widget.leaves,
                size: widget.treeSize,
                grownToday: widget.grownToday,
                label: widget.label,
              ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: widget.moves
              ? RepaintBoundary(
                  child: ClipRect(
                    child: CustomPaint(
                      painter: _LivingPainter(
                        wind: _wind,
                        shape: _shape,
                        grownToday: widget.grownToday,
                        colors: context.hb,
                        night: Theme.of(context).brightness == Brightness.dark,
                        left: widget.treeLeft,
                        bottom: widget.treeBottom,
                        treeSize: widget.treeSize,
                      ),
                    ),
                  ),
                )
              : const Scene(
                  height: double.infinity,
                  hill: LivingTree.hill,
                  sun: LivingTree.sun,
                  sunRadius: LivingTree.sunRadius,
                ),
        ),
        tree,
      ],
    );
  }
}

/// A leaf that flies up when today's leaf opens.
class _Mote {
  _Mote(math.Random r, this.x, this.y, double now)
    : drift = r.nextDouble() * 260 - 130,
      rise = 90 + r.nextDouble() * 210,
      angle = r.nextDouble() * _turn,
      size = 16 + r.nextDouble() * 14,
      start = now + .1 + r.nextDouble() * .5,
      lasts = 1.2 + r.nextDouble() * 1.2;
  final double x, y, drift, rise, angle, size, start, lasts;
}

/// The clock of the scene, and what has happened in it. Times are in seconds.
class _Wind extends ChangeNotifier implements TreeWind {
  final _random = math.Random();
  double now = 0;
  double _gustAt = -99, _gustPower = 0, _breeze = 0, _pulse = 0;
  double _openedAt = -99;
  Leaf? _opened;
  ({Leaf leaf, double at})? fallen;
  List<_Mote> motes = [];

  void advance(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    // Fast screens ask for 120 pictures a second. Half of that looks the same here.
    if (t >= now && t - now < 1 / 75) return;
    now = t;
    _breeze = math.max(0, math.sin(t * .43) + math.sin(t * .71 + 1) - .7) * .35;
    motes = motes.where((m) => t - m.start < m.lasts).toList();
    if (fallen case (leaf: _, :final at) when t - at > 6) fallen = null;
    _pulse = _opened == null ? -1 : (t - _openedAt - .1) * 620;
    if (_pulse > 1600) _opened = null;
    notifyListeners();
  }

  /// The clock begins again at zero, so nothing that happened may lie ahead of it.
  void restart() {
    now = 0;
    _gustAt = _openedAt = -99;
    _opened = fallen = null;
    motes = [];
  }

  void gust(double power) {
    _gustAt = now;
    _gustPower = power;
  }

  void open(Leaf leaf, {required bool newStage}) {
    gust(newStage ? 1.25 : .8);
    _openedAt = now;
    _opened = leaf;
    double around(double middle, double reach) => middle + (_random.nextDouble() * 2 - 1) * reach;
    motes = [
      for (var i = 0; i < (newStage ? 34 : 14); i++)
        newStage
            ? _Mote(_random, around(500, 300), around(450, 200), now)
            : _Mote(_random, around(leaf.base.x + 10, 50), around(leaf.base.y, 40), now),
    ];
  }

  /// Lets a leaf fall from the left side, where it is seen against the hill.
  void drop(TreeShape shape) {
    if (shape.leaves.isEmpty) return;
    double side(Leaf l) => l.base.x - l.base.y * .2;
    final leaf = shape.leaves.reduce((a, b) => side(b) < side(a) ? b : a);
    fallen = (leaf: leaf, at: now + .6);
  }

  /// How open the newest leaf is. It goes a little too far and comes back.
  double get opening {
    final u = ((now - _openedAt) / 1.1).clamp(0.0, 1.0) - 1;
    return math.max(0, 1 + 2.7 * u * u * u + 1.7 * u * u);
  }

  /// A gust comes in from the left and dies down.
  double _gust(double x) {
    final since = now - _gustAt - x / 2600;
    return since <= 0 || since > 6
        ? 0
        : _gustPower * math.min(1, since * 5) * math.exp(-since * 1.5);
  }

  @override
  double sway(double x, double y) {
    final height = (TreeShape.ground - y) / TreeShape.ground;
    if (height <= 0) return 0;
    final since = now - _gustAt;
    return math.pow(height, 1.7) *
        (13 * math.sin(now * 1.05 - x * .0016) +
            5 * math.sin(now * 2.3 - x * .004) +
            34 * _breeze +
            52 * _gust(x) * math.sin(since * 6.2 - x * .002));
  }

  @override
  double turn(Leaf leaf, int i) {
    final phase = i * 2.4;
    return math.sin(now * (1.6 + i * .618 % 1.5) + phase) * (.05 + _breeze * .12) +
        math.sin(now * 13 + phase) * _gust(leaf.base.x) * .3;
  }

  /// A wave of light runs through the crown from the leaf that opened.
  @override
  double swell(Leaf leaf) {
    final from = _opened;
    if (from == null || _pulse <= 0) return 1;
    final dx = leaf.base.x - from.base.x, dy = leaf.base.y - from.base.y;
    final off = (math.sqrt(dx * dx + dy * dy) - _pulse).abs();
    return off < 130 ? 1 + .32 * (1 - off / 130) : 1;
  }
}

class _LivingPainter extends CustomPainter {
  _LivingPainter({
    required this.wind,
    required this.shape,
    required this.grownToday,
    required this.colors,
    required this.night,
    required this.left,
    required this.bottom,
    required this.treeSize,
  }) : super(repaint: wind);

  final _Wind wind;
  final TreeShape shape;
  final bool grownToday;
  final HbColors colors;
  final bool night;
  final double left, bottom, treeSize;

  static final _cloud = Path()
    ..moveTo(0, 0)
    ..cubicTo(20, -26, 52, -22, 62, -8)
    ..cubicTo(78, -20, 104, -10, 102, 8)
    ..cubicTo(116, 10, 116, 26, 102, 26)
    ..lineTo(-8, 26)
    ..cubicTo(-24, 24, -20, 4, 0, 0)
    ..close();

  static Paint _fill(Color color, [double opacity = 1]) =>
      Paint()..color = color.withValues(alpha: opacity.clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, _fill(colors.sky));
    if (night) _stars(canvas, size);
    ScenePainter.paintSun(canvas, size, LivingTree.sun, LivingTree.sunRadius, colors);
    _clouds(canvas, size);
    if (!night) _birds(canvas, size);
    ScenePainter.paintHills(canvas, size, LivingTree.hill, colors);
    canvas
      ..save()
      ..translate(left, size.height - bottom - treeSize);
    paintTree(canvas, treeSize, shape, colors, newest: grownToday ? wind.opening : 0, wind: wind);
    canvas.scale(treeSize / 1000);
    _loose(canvas);
    canvas.restore();
    night ? _fireflies(canvas, size) : _butterfly(canvas, size);
  }

  void _stars(Canvas canvas, Size size) {
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(
        Offset(i * .618 % 1 * size.width, i * .755 % 1 * 210 + 8),
        i % 3 == 0 ? 1.7 : 1.1,
        _fill(colors.sun, .25 + .55 * math.sin(wind.now * .7 + i * 1.9).abs()),
      );
    }
  }

  void _clouds(Canvas canvas, Size size) {
    final paint = night ? _fill(colors.hillFar, .55) : _fill(Colors.white, .8);
    for (final (y, scale, speed, start) in const [
      (44.0, .72, 5.0, 60.0),
      (128.0, .5, 3.2, 300.0),
      (84.0, .4, 4.0, 470.0),
    ]) {
      canvas
        ..save()
        ..translate((start + wind.now * speed) % (size.width + 260) - 130, y)
        ..scale(scale)
        ..drawPath(_cloud, paint)
        ..restore();
    }
  }

  void _birds(Canvas canvas, Size size) {
    final way = wind.now % 17 / 9;
    if (way >= 1) return;
    final pen = Paint()
      ..color = colors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final x = -30 + way * (size.width + 90) - i * 22;
      final y = 92 - way * 34 + i * 9 + math.sin(wind.now * 2 + i) * 3;
      final flap = math.sin(wind.now * 11 + i) * 5;
      canvas.drawPath(
        Path()
          ..moveTo(x - 8, y - flap)
          ..quadraticBezierTo(x - 3, y - 3, x, y)
          ..quadraticBezierTo(x + 3, y - 3, x + 8, y - flap),
        pen,
      );
    }
  }

  /// Leaves that have left the tree, in the tree's own box.
  void _loose(Canvas canvas) {
    for (final m in wind.motes) {
      final u = (wind.now - m.start) / m.lasts;
      if (u < 0) continue;
      final path = Path();
      addLeaf(
        path,
        m.x + m.drift * u + math.sin(u * 9 + m.angle) * 12,
        m.y - m.rise * u * (1.5 - u * .5),
        m.angle + u * 4,
        m.size * (1 - u * .4),
        .4,
      );
      canvas.drawPath(path, _fill(colors.newLeaf, (1 - u) * .95));
    }
    if (wind.fallen case (:final leaf, :final at)) {
      final since = wind.now - at;
      final u = (since / 3).clamp(0.0, 1.0);
      final swing = math.sin(u * 11);
      final path = Path();
      addLeaf(
        path,
        leaf.base.x + swing * 70 * (1 - u * .6) - u * 60,
        leaf.base.y + (905 - leaf.base.y) * (u * u * .5 + u * .5),
        leaf.angle + swing * .8 * (1 - u) + u * (math.pi - leaf.angle),
        leaf.length,
        leaf.breadth,
      );
      canvas.drawPath(path, _fill(colors.leaves[3], since > 5 ? 6 - since : 1));
    }
  }

  void _butterfly(Canvas canvas, Size size) {
    final t = wind.now, w = size.width;
    final wings = .35 + .65 * math.sin(t * 9).abs();
    final paint = _fill(const Color(0xFFD9682E));
    canvas
      ..save()
      ..translate(
        w * .42 + math.sin(t * .42) * w * .2 + math.sin(t * 1.7) * 12,
        size.height - 108 + math.sin(t * .9) * 22 + math.cos(t * 2.3) * 6,
      )
      ..rotate(math.cos(t * .42) * .35);
    for (final side in const [-1, 1]) {
      canvas
        ..drawOval(
          Rect.fromCenter(center: Offset(side * 5 * wings, -3), width: 10.8 * wings, height: 10.4),
          paint,
        )
        ..drawOval(
          Rect.fromCenter(center: Offset(side * 4 * wings, 4), width: 7.6 * wings, height: 7.6),
          paint,
        );
    }
    canvas
      ..drawLine(
        const Offset(0, -6),
        const Offset(0, 6),
        Paint()
          ..color = colors.ink
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
  }

  void _fireflies(Canvas canvas, Size size) {
    const glow = Color(0xFFF7E27A);
    final t = wind.now, w = size.width;
    for (var i = 0; i < 11; i++) {
      final light = math.sin(t * 1.3 + i * 2.4);
      if (light <= 0) continue;
      final at = Offset(
        w * .12 + i * 71 % (w * .84) + math.sin(t * .5 + i * 2) * 20,
        size.height - 179 + i * 37 % 115 + math.cos(t * .7 + i) * 13,
      );
      canvas
        ..drawCircle(at, 7, _fill(glow, light * .22))
        ..drawCircle(at, 2, _fill(glow, light));
    }
  }

  @override
  bool shouldRepaint(_LivingPainter old) =>
      old.shape != shape ||
      old.grownToday != grownToday ||
      old.colors != colors ||
      old.night != night ||
      old.left != left ||
      old.bottom != bottom ||
      old.treeSize != treeSize;
}

/// Plays birds, or crickets in the dark theme, while [child] is on screen and the app is
/// in front.
class Birdsong extends StatefulWidget {
  const Birdsong({super.key, required this.child});
  final Widget child;

  @override
  State<Birdsong> createState() => _BirdsongState();
}

class _BirdsongState extends State<Birdsong> with WidgetsBindingObserver {
  late Sounds _sounds;
  Background? _asked;
  bool _inFront = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _inFront = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Inactive is also when the notification shade is pulled down, so that changes nothing.
    if (state == AppLifecycleState.inactive) return;
    _inFront = state == AppLifecycleState.resumed;
    _listen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sounds = HabitreeScope.of(context).sounds;
    _listen();
  }

  void _listen() {
    // Flutter stops the tickers of a page that another one covers.
    final wanted = _inFront && context.app.settings.birdsong && TickerMode.valuesOf(context).enabled
        ? Theme.of(context).brightness == Brightness.dark
              ? Background.crickets
              : Background.birds
        : null;
    if (wanted == _asked) return;
    _asked = wanted;
    _sounds.background(wanted);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_asked != null) _sounds.background(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
