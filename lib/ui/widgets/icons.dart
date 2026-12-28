import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The design's stroke icons, drawn in a 24 by 24 box.
const Map<String, String> _paths = {
  'leaf': 'M5 19C5 9 11 4 20 4c0 9-5 15-15 15zM5 19l8-8',
  'cal': 'M4 6h16v14H4zM4 10.5h16M8.5 3.5v4M15.5 3.5v4',
  'bars': 'M5 20v-7M12 20V5M19 20v-10',
  'sliders': 'M4 7h9M17 7h3M4 17h3M11 17h9M15 4.7v4.6M9 14.7v4.6',
  'plus': 'M12 5v14M5 12h14',
  'check': 'M5 12.5l4.5 4.5L19 7.5',
  'back': 'M15 5l-7 7 7 7',
  'forward': 'M9 5l7 7-7 7',
  'dots': 'M12 5.5v.01M12 12v.01M12 18.5v.01',
  'walk': 'M4 16.5c3 0 3-2 3-5.5l4 1.5c1 2.5 3 3 6 3.5 2.5.5 3 1.5 3 3H4zM11 12.5l1.5-2',
  'book':
      'M12 6.5C9.5 4.8 6.5 4.5 3.5 5v13.5c3-.5 6-.2 8.5 1.5 2.5-1.7 5.5-2 8.5-1.5V5c-3-.5-6-.2-8.5 1.5zM12 6.5V20',
  'calm':
      'M12 5.5a2 2 0 1 0 .01 0M12 10v5M4 19c3 0 5-1.5 8-4 3 2.5 5 4 8 4M12 10.5L7 14.5M12 10.5l5 4',
  'cup':
      'M5 9h12v6a4 4 0 0 1-4 4H9a4 4 0 0 1-4-4zM17 10.5h1.5a2.2 2.2 0 0 1 0 4.5H17M9 3.5v2.5M13 3.5v2.5',
  'gym': 'M3.5 10v4M6.5 7.5v9M17.5 7.5v9M20.5 10v4M6.5 12h11',
  'water': 'M12 3.5c3.5 4.2 5.5 7 5.5 10a5.5 5.5 0 0 1-11 0c0-3 2-5.8 5.5-10z',
  'music': 'M9 17.5V6l10-2v11.5M9 17.5a2.5 2.5 0 1 1-.01-.1M19 15.5a2.5 2.5 0 1 1-.01-.1',
  'phone': 'M7 3.5h10v17H7zM11 17.5h2',
  'cloud':
      'M7.5 18.5a4 4 0 0 1-.3-8A5.5 5.5 0 0 1 17.7 11a3.8 3.8 0 0 1-.7 7.5z',
};

const shieldPath = 'M12 3.5l7.5 2.8v5.2c0 4.6-3 7.6-7.5 9.3-4.5-1.7-7.5-4.7-7.5-9.3V6.3z';
const leafPath = 'M12 21C4.5 16.5 4 9 12 3c8 6 7.5 13.5 0 18z';

/// Icons a person can pick for a habit, with the kind of thing each one shows.
const habitIcons = ['water', 'walk', 'book', 'calm', 'cup', 'gym'];

final Map<String, Path> _parsed = {};

Path svgPath(String d) => _parsed.putIfAbsent(d, () => _parse(d));

/// Reads the parts of SVG path syntax that the design uses.
Path _parse(String d) {
  final path = Path();
  final tokens = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)').allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  var command = '';
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[A-Za-z]').hasMatch(tokens[i])) command = tokens[i++];
    final relative = command == command.toLowerCase();
    final ox = relative ? x : 0.0, oy = relative ? y : 0.0;
    switch (command.toUpperCase()) {
      case 'M':
        x = ox + next();
        y = oy + next();
        path.moveTo(x, y);
        (startX, startY) = (x, y);
        command = relative ? 'l' : 'L';
      case 'L':
        x = ox + next();
        y = oy + next();
        path.lineTo(x, y);
      case 'H':
        x = ox + next();
        path.lineTo(x, y);
      case 'V':
        y = oy + next();
        path.lineTo(x, y);
      case 'C':
        final x1 = ox + next(), y1 = oy + next(), x2 = ox + next(), y2 = oy + next();
        x = ox + next();
        y = oy + next();
        path.cubicTo(x1, y1, x2, y2, x, y);
      case 'A':
        final rx = next(), ry = next(), turn = next();
        final large = next() == 1, sweep = next() == 1;
        x = ox + next();
        y = oy + next();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: turn * math.pi / 180,
          largeArc: large,
          clockwise: sweep,
        );
      case 'Z':
        path.close();
        (x, y) = (startX, startY);
      default:
        throw FormatException('Path command $command', d);
    }
  }
  return path;
}

class HbIcon extends StatelessWidget {
  const HbIcon(this.name, {super.key, this.size = 24, this.color, this.stroke = 2, this.label});
  final String name;
  final double size;
  final Color? color;
  final double stroke;

  /// Spoken by screen readers. Leave out when nearby text says the same thing.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final icon = CustomPaint(
      size: Size.square(size),
      painter: _IconPainter(
        _paths[name] ?? _paths['leaf']!,
        color ?? DefaultTextStyle.of(context).style.color ?? Theme.of(context).colorScheme.onSurface,
        stroke,
      ),
    );
    return label == null
        ? ExcludeSemantics(child: icon)
        : Semantics(label: label, image: true, child: icon);
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.d, this.color, this.stroke);
  final String d;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      svgPath(d),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.d != d || old.color != color || old.stroke != stroke;
}

/// A habit's icon in white on its own color.
class HabitDisc extends StatelessWidget {
  const HabitDisc({super.key, required this.icon, required this.color, this.size = 40});
  final String icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: HbIcon(icon, size: (size * .56).roundToDouble(), color: Colors.white, stroke: 1.9),
  );
}
