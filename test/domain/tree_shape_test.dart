import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/domain/tree_shape.dart';

void main() {
  test('has exactly one leaf for each growth point, at every size', () {
    for (var n = 0; n <= 365; n += n < 20 ? 1 : 23) {
      expect(TreeShape.withLeaves(n).leaves.length, n);
    }
    expect(TreeShape.withLeaves(365).leaves.length, 365);
    expect(TreeShape.withLeaves(-1).leaves, isEmpty);
  });

  test('draws the same trees as the design, leaf by leaf', () {
    final fixture =
        jsonDecode(File('test/domain/tree_fixture.json').readAsStringSync())
            as Map<String, Object?>;
    fixture.forEach((count, value) {
      final expected = value! as Map<String, Object?>;
      final shape = TreeShape.withLeaves(int.parse(count));
      void same(Leaf leaf, Object? point, String where) {
        final p = (point! as List<Object?>).cast<int>();
        expect(leaf.base.x, closeTo(p[0], .51), reason: '$count $where x');
        expect(leaf.base.y, closeTo(p[1], .51), reason: '$count $where y');
      }

      same(shape.leaves.last, expected['last'], 'last');
      final older = shape.leaves.sublist(0, shape.leaves.length - 1);
      (expected['tones']! as Map<String, Object?>).forEach((tone, points) {
        final mine = older.where((l) => '${l.tone}' == tone).toList();
        final theirs = points! as List<Object?>;
        expect(mine.length, theirs.length, reason: '$count tone $tone');
        for (var i = 0; i < mine.length; i++) {
          same(mine[i], theirs[i], 'tone $tone leaf $i');
        }
      });
    });
  });

  test('a full tree is quick enough to draw without a pause', () {
    TreeShape.withLeaves(300);
    final watch = Stopwatch()..start();
    TreeShape.withLeaves(364);
    expect(watch.elapsedMilliseconds, lessThan(500));
  });
}
