import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../data/settings.dart';
import '../domain/notification_plan.dart';
import '../domain/widget_plan.dart';
import '../l10n/app_localizations.dart';
import '../services/home_widget.dart';
import '../services/notifications.dart';
import 'controller.dart';

/// Keeps what Android shows outside the app, the reminders and the home screen widget,
/// in step with the records.
class Outside {
  Outside({required this.app, required this.reminders, required this.widget});
  final AppController app;
  final Reminders reminders;
  final HomeWidgetPort widget;

  Future<void>? _running;
  bool _again = false;

  /// Safe to call often. Calls made while one is running become a single later run.
  Future<void> update() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = () async {
      do {
        _again = false;
        await _update();
      } while (_again);
    }().whenComplete(() => _running = null);
  }

  Future<void> _update() async {
    final settings = app.settings;
    final l = wordsFor(settings.language);
    // One failing must not stop the other, and neither may disturb the app.
    try {
      final plan = planNotices(app.data, app.now, settings.notices, rules: app.rules);
      await reminders.book(
        plan,
        (n) => noticeText(
          n,
          l,
          showNames: settings.namesInNotifications,
          shieldDays: app.rules.shieldDays,
        ),
        l,
      );
    } catch (e) {
      debugPrint('Booking reminders failed: $e');
    }
    try {
      final days = planWidget(app.data, app.today, rules: app.rules);
      final now = app.now;
      await widget.show(
        widgetText(days, l, showNames: settings.namesOnWidget),
        app.ledger.points,
        [
          for (var i = 1; i < widgetDays; i++) DateTime(now.year, now.month, now.day + i, 0, 0, 5),
        ],
      );
    } catch (e) {
      debugPrint('Updating the widget failed: $e');
    }
  }
}

/// The app's words where there is no screen to ask.
L10n wordsFor(AppLanguage language) {
  final code = switch (language) {
    AppLanguage.en => 'en',
    AppLanguage.hi => 'hi',
    AppLanguage.system =>
      PlatformDispatcher.instance.locales
              .map((l) => l.languageCode)
              .where((c) => c == 'en' || c == 'hi')
              .firstOrNull ??
          'en',
  };
  return lookupL10n(Locale(code));
}
