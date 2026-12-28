import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/tree_shape.dart';
import '../domain/widget_plan.dart';
import '../l10n/app_localizations.dart';
import '../ui/format.dart';
import '../ui/theme.dart';
import '../ui/widgets/tree.dart';

/// The address the widget sends when someone ticks a habit on it.
class WidgetTick {
  const WidgetTick(this.habitId, this.day, {required this.done});
  final String habitId;
  final int day;
  final bool done;

  static WidgetTick? read(Uri? uri) {
    if (uri?.host != 'tick') return null;
    final q = uri!.queryParameters;
    final day = int.tryParse(q['day'] ?? '');
    final id = q['id'];
    if (id == null || day == null) return null;
    return WidgetTick(id, day, done: q['done'] == '1');
  }
}

/// The words and numbers for the widget, by day number. Habit names are left out
/// completely unless the person allowed them, so they never reach the home screen.
String widgetText(List<WidgetDay> days, L10n l, {required bool showNames}) => jsonEncode({
  'more': l.widgetSeeAll,
  'days': {
    for (final d in days)
      '${d.day}': {
        'done': d.done,
        'total': d.habits.length,
        'line': d.habits.isEmpty ? l.widgetRest : l.widgetDone(d.done, d.habits.length),
        'stage': l.widgetStage(stageText(l, d.stage), d.points),
        if (showNames)
          'habits': [
            for (final (habit, done) in d.habits)
              {'id': habit.id, 'name': habit.name, 'done': done},
          ],
      },
  },
});

abstract interface class HomeWidgetPort {
  Future<void> show(String text, int points, List<DateTime> refreshAt);
}

class AndroidHomeWidget implements HomeWidgetPort {
  static const _name = 'HabitreeWidget';
  int? _drawn;

  /// Asks the home screen to add the widget. False when it cannot be asked.
  static Future<bool> add() async {
    if (await HomeWidget.isRequestPinWidgetSupported() != true) return false;
    await HomeWidget.requestPinWidget(androidName: _name);
    return true;
  }

  @override
  Future<void> show(String text, int points, List<DateTime> refreshAt) async {
    if (_drawn != points) {
      try {
        await _drawTree(points);
        _drawn = points;
      } catch (e) {
        // The numbers still matter when the picture cannot be drawn.
        debugPrint('Widget picture failed: $e');
      }
    }
    await HomeWidget.saveWidgetData('plan', text);
    await HomeWidget.updateWidget(androidName: _name);
    await HomeWidget.scheduleWidgetUpdates(refreshAt, androidName: _name);
  }

  Future<void> _drawTree(int points) async {
    final folder = Directory(p.join((await getApplicationSupportDirectory()).path, 'widget'));
    await folder.create(recursive: true);
    for (final (mode, colors) in [('light', HbColors.light), ('dark', HbColors.dark)]) {
      // Written beside the old picture and then swapped, so the widget never reads half.
      final file = File(p.join(folder.path, 'tree-$mode.png'));
      final fresh = File('${file.path}.new');
      await fresh.writeAsBytes(await treePicture(points, colors), flush: true);
      await fresh.rename(file.path);
      await HomeWidget.saveWidgetData('tree-$mode', file.path);
    }
  }
}

/// A square PNG of the tree with nothing behind it.
Future<Uint8List> treePicture(int points, HbColors colors, {int size = 400}) async {
  final recorder = ui.PictureRecorder();
  paintTreeWithCount(
    ui.Canvas(recorder),
    size.toDouble(),
    TreeShape.withLeaves(points),
    colors,
    points,
    0,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}
