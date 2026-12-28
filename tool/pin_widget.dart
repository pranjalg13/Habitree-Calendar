import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

/// Used only by device_check.py: asks the launcher to add the widget, because a script
/// cannot drag one onto the home screen.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  await HomeWidget.requestPinWidget(androidName: 'HabitreeWidget');
}
