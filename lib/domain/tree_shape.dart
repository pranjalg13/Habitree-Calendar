import 'dart:math' as math;

/// A point in the tree's own 1000 by 1000 box. The ground is at y = 960.
typedef TreePoint = ({double x, double y});

/// One twig or piece of trunk.
class Limb {
  const Limb(this.from, this.to, this.width);
  final TreePoint from;
  final TreePoint to;
  final double width;
}

/// One leaf, hanging from [base] and pointing along [angle] (radians, y down).
class Leaf {
  const Leaf(this.base, this.angle, this.length, this.breadth, this.tone);
  final TreePoint base;
  final double angle;
  final double length;

  /// Half width as a share of the length.
  final double breadth;

  /// 0 is deepest in shade and 3 is brightest.
  final int tone;
}

/// The drawing of a tree with exactly [leaves].length leaves.
///
/// Up to 14 leaves it is a stem with paired leaves. After that, leaves are spread
/// through the crown in a sunflower spiral and branches grow out to reach them.
/// The same count always gives the same tree. The last leaf is the newest one.
class TreeShape {
  const TreeShape({this.stem, required this.limbs, required this.leaves});

  /// The four control points and width of the stem, for a sprout only.
  final ({List<TreePoint> points, double width})? stem;
  final List<Limb> limbs;
  final List<Leaf> leaves;

  static const double ground = 960;
  static const int sproutLeaves = 14;
  static final Map<int, TreeShape> _cache = {};

  factory TreeShape.withLeaves(int count) => _cache.putIfAbsent(
    count,
    () => count <= 0
        ? const TreeShape(limbs: [], leaves: [])
        : count <= sproutLeaves
        ? _sprout(count)
        : _tree(count),
  );

  static TreeShape _sprout(int n) {
    final height = 150.0 + n * 26;
    double sway(double t) => 500 + 22 * math.sin(t * 2.6);
    final leaves = <Leaf>[];
    for (var i = 0; i < n; i++) {
      final newest = i == n - 1;
      final t = n > 1 ? 1 - (n - 1 - i) * (.8 / math.max(n, 3)) : 1.0;
      final side = i.isOdd ? 1 : -1;
      leaves.add(
        Leaf(
          (x: sway(t) + 8 * math.sin(3 * t), y: ground - height * t),
          -math.pi / 2 + side * (newest ? .5 : .95),
          (n < 5 ? 150 : 128) * (1.05 - .3 * t),
          .36,
          1 + i % 2,
        ),
      );
    }
    return TreeShape(
      stem: (
        points: [
          (x: 500, y: ground),
          (x: 520, y: ground - height * .35),
          (x: 534, y: ground - height * .7),
          (x: sway(1), y: ground - height),
        ],
        width: 13 + n * .5,
      ),
      limbs: const [],
      leaves: leaves,
    );
  }

  static TreeShape _tree(int n) {
    final random = _Twister(11);
    final f = math.sqrt(n / 365);
    final radius = 120 + 262 * f;
    final trunk = 130 + 150 * f;
    final centreY = ground - trunk - radius * .72;

    final targets = <TreePoint>[];
    for (var i = 0; i < n; i++) {
      final turn = i * 2.399963 + .4;
      final r =
          math.sqrt((i + .5) / n) *
          (1 + .10 * math.sin(3 * turn + .6) + .06 * math.sin(5 * turn));
      final up = math.sin(turn);
      final x = 500 + radius * 1.12 * r * math.cos(turn);
      final y = centreY + radius * .86 * r * up * (up < 0 ? 1 : .74);
      final dx = random.between(-7, 7);
      targets.add((x: x + dx, y: y + random.between(-7, 7)));
    }

    // The trunk, then branches that grow a step at a time towards the leaves.
    final nodes = <TreePoint>[(x: 500, y: ground)];
    final parent = <int>[-1];
    final step = math.max(12.0, radius * .055);
    var y = ground;
    while (y > centreY + radius * .52) {
      y -= step;
      nodes.add((x: 500 + 12 * math.sin((ground - y) / 90) * f * 1.6, y: y));
      parent.add(nodes.length - 2);
    }

    final nearest = List<int>.filled(n, 0);
    final distance = List<double>.filled(n, double.infinity);
    var checked = 0;
    void lookAtNewNodes() {
      for (var i = 0; i < n; i++) {
        for (var k = checked; k < nodes.length; k++) {
          final dx = nodes[k].x - targets[i].x, dy = nodes[k].y - targets[i].y;
          final d = dx * dx + dy * dy;
          if (d < distance[i]) {
            distance[i] = d;
            nearest[i] = k;
          }
        }
      }
      checked = nodes.length;
    }

    final attached = List<int?>.filled(n, null);
    for (var round = 0; round < 220 && attached.contains(null); round++) {
      lookAtNewNodes();
      final pull = <int, ({double x, double y})>{};
      for (var i = 0; i < n; i++) {
        if (attached[i] != null) continue;
        final node = nearest[i];
        final d = math.sqrt(distance[i]);
        if (d < step * 1.7) {
          attached[i] = node;
          continue;
        }
        final old = pull[node] ?? (x: 0.0, y: 0.0);
        pull[node] = (
          x: old.x + (targets[i].x - nodes[node].x) / d,
          y: old.y + (targets[i].y - nodes[node].y) / d,
        );
      }
      pull.forEach((node, force) {
        final fy = force.y - .12;
        final size = math.sqrt(force.x * force.x + fy * fy);
        final m = size == 0 ? 1 : size;
        nodes.add((x: nodes[node].x + step * force.x / m, y: nodes[node].y + step * fy / m));
        parent.add(node);
      });
    }
    lookAtNewNodes();

    final carried = List<int>.filled(nodes.length, 0);
    for (var i = 0; i < n; i++) {
      attached[i] ??= nearest[i];
      carried[attached[i]!]++;
    }
    for (var k = nodes.length - 1; k > 0; k--) {
      carried[parent[k]] += carried[k];
    }
    final limbs = <Limb>[
      for (var k = 1; k < nodes.length; k++)
        if (carried[k] > 0)
          Limb(
            nodes[parent[k]],
            nodes[k],
            math.max(4, (16 + 38 * f) * math.pow(carried[k] / n, .52)).toDouble(),
          ),
    ]..sort((a, b) => b.width.compareTo(a.width));

    final leaves = <Leaf>[];
    for (var i = 0; i < n; i++) {
      final node = nodes[attached[i]!], target = targets[i];
      final dx = target.x - node.x, dy = target.y - node.y;
      var angle = math.sqrt(dx * dx + dy * dy) > 4
          ? math.atan2(dy, dx)
          : random.between(0, 6.28);
      angle += random.between(-.5, .5);
      final length = (96 - 34 * f) * random.between(.85, 1.15);
      final light =
          (centreY - target.y) / radius +
          (500 - target.x) / radius * .45 +
          random.between(-.35, .35);
      leaves.add(
        Leaf(
          (x: (node.x + target.x) / 2, y: (node.y + target.y) / 2),
          angle,
          length,
          .42,
          light < -.4
              ? 0
              : light < .05
              ? 1
              : light < .6
              ? 2
              : 3,
        ),
      );
    }
    return TreeShape(limbs: limbs, leaves: leaves);
  }
}

/// Mersenne Twister, seeded and read the way the design's generator does it, so
/// the app draws the same trees as the design on every device and Dart version.
class _Twister {
  _Twister(int seed) {
    _state[0] = 19650218;
    for (var i = 1; i < _n; i++) {
      final prev = _state[i - 1] ^ (_state[i - 1] >> 30);
      _state[i] = (1812433253 * prev + i) & _mask;
    }
    var i = 1;
    for (var k = 0; k < _n; k++) {
      final prev = _state[i - 1] ^ (_state[i - 1] >> 30);
      _state[i] = ((_state[i] ^ (prev * 1664525)) + seed) & _mask;
      if (++i >= _n) {
        _state[0] = _state[_n - 1];
        i = 1;
      }
    }
    for (var k = 0; k < _n - 1; k++) {
      final prev = _state[i - 1] ^ (_state[i - 1] >> 30);
      _state[i] = ((_state[i] ^ (prev * 1566083941)) - i) & _mask;
      if (++i >= _n) {
        _state[0] = _state[_n - 1];
        i = 1;
      }
    }
    _state[0] = 0x80000000;
  }

  static const int _n = 624, _m = 397, _mask = 0xFFFFFFFF;
  final List<int> _state = List<int>.filled(_n, 0);
  int _at = _n;

  int _next32() {
    if (_at >= _n) {
      for (var k = 0; k < _n; k++) {
        final y = (_state[k] & 0x80000000) | (_state[(k + 1) % _n] & 0x7FFFFFFF);
        _state[k] = _state[(k + _m) % _n] ^ (y >> 1) ^ (y.isOdd ? 0x9908B0DF : 0);
      }
      _at = 0;
    }
    var y = _state[_at++];
    y ^= y >> 11;
    y ^= (y << 7) & 0x9D2C5680;
    y ^= (y << 15) & 0xEFC60000;
    return y ^ (y >> 18);
  }

  double between(double a, double b) {
    final high = _next32() >> 5, low = _next32() >> 6;
    return a + (b - a) * ((high * 67108864.0 + low) / 9007199254740992.0);
  }
}
