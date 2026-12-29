import 'package:material_ui/material_ui.dart';

import '../app/controller.dart';
import '../services/files.dart';
import '../services/notifications.dart';
import '../services/sounds.dart';

/// Gives every screen the controller and the phone's services. Screens that read
/// [app] rebuild when it changes.
class HabitreeScope extends InheritedNotifier<AppController> {
  const HabitreeScope({
    super.key,
    required AppController app,
    required this.reminders,
    required this.files,
    required this.sounds,
    required this.addWidget,
    required this.openPage,
    required super.child,
  }) : super(notifier: app);

  final Reminders reminders;
  final Files files;
  final Sounds sounds;

  /// Asks Android to add the home screen widget. False when it cannot be asked.
  final Future<bool> Function() addWidget;

  /// Opens a web page in the browser. False when nothing can open it.
  final Future<bool> Function(Uri) openPage;

  AppController get app => notifier!;

  static HabitreeScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HabitreeScope>()!;
}

extension ScopeContext on BuildContext {
  AppController get app => HabitreeScope.of(this).app;
}
