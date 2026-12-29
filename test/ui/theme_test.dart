import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/ui/screens/habit_form.dart';
import 'package:habitree/ui/theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  for (final (name, c) in [('light', HbColors.light), ('dark', HbColors.dark)]) {
    test('$name text reaches 4.5 to 1 and shapes 3 to 1', () {
      final words = {
        'ink on surface': (c.ink, c.surface),
        'ink on soft': (c.ink, c.surfaceSoft),
        'ink on sky': (c.ink, c.sky),
        'ink on selected': (c.ink, c.primarySoft),
        'muted on surface': (c.inkMuted, c.surface),
        'muted on soft': (c.inkMuted, c.surfaceSoft),
        'primary on surface': (c.primary, c.surface),
        'primary on soft': (c.primary, c.surfaceSoft),
        'button': (c.onPrimary, c.primary),
        'surface on ink': (c.surface, c.ink),
      };
      words.forEach((k, v) => expect(contrast(v.$1, v.$2), greaterThanOrEqualTo(4.5), reason: k));
      final shapes = {
        'edge': (c.edge, c.surface),
        'edge on soft': (c.edge, c.surfaceSoft),
        'partial': (c.partial, c.surface),
        'shield': (c.shield, c.surface),
        'shield mark': (c.onShield, c.shield),
      };
      shapes.forEach((k, v) => expect(contrast(v.$1, v.$2), greaterThanOrEqualTo(3), reason: k));
    });
  }

  test('white icons can be seen on every habit color', () {
    for (final color in habitColors) {
      expect(contrast(const Color(0xFFFFFFFF), Color(color)), greaterThanOrEqualTo(4.5));
    }
  });
}
