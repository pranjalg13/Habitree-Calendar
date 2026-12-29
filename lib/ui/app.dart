import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/controller.dart';
import '../data/settings.dart';
import '../l10n/app_localizations.dart';
import '../services/files.dart';
import '../services/notifications.dart';
import '../services/sounds.dart';
import 'format.dart';
import 'scope.dart';
import 'screens/calendar.dart';
import 'screens/merge.dart';
import 'screens/onboarding.dart';
import 'screens/settings.dart';
import 'screens/statistics.dart';
import 'screens/today.dart';
import 'screens/welcome_back.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/icons.dart';

class HabitreeApp extends StatefulWidget {
  const HabitreeApp({
    super.key,
    required this.app,
    required this.reminders,
    required this.files,
    required this.sounds,
    required this.addWidget,
    required this.openPage,
    this.home,
    this.widgetTaps,
  });
  final AppController app;
  final Reminders reminders;
  final Files files;
  final Sounds sounds;
  final Future<bool> Function() addWidget;
  final Future<bool> Function(Uri) openPage;

  /// Replaces the usual first screen, for tests.
  final Widget? home;

  /// Fires when the home screen widget is tapped, which should bring up Today.
  final Stream<Object?>? widgetTaps;

  @override
  State<HabitreeApp> createState() => _HabitreeAppState();
}

class _HabitreeAppState extends State<HabitreeApp> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  final _home = GlobalKey<_HomeScreenState>();
  StreamSubscription<Object?>? _taps;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _taps = widget.widgetTaps?.listen((_) {
      _navigator.currentState?.popUntil((r) => r.isFirst);
      _home.currentState?.showToday();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    widget.reminders.forget();
    widget.app.resume();
  }

  /// The reminders and the widget use the phone's language too.
  @override
  void didChangeLocales(List<Locale>? locales) => widget.app.onChanged?.call();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _taps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HabitreeScope(
    app: widget.app,
    reminders: widget.reminders,
    files: widget.files,
    sounds: widget.sounds,
    addWidget: widget.addWidget,
    openPage: widget.openPage,
    child: Builder(
      builder: (context) {
        final settings = context.app.settings;
        return MaterialApp(
          navigatorKey: _navigator,
          onGenerateTitle: (context) => context.l.appName,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          locale: switch (settings.language) {
            AppLanguage.system => null,
            AppLanguage.en => const Locale('en'),
            AppLanguage.hi => const Locale('hi'),
          },
          theme: habitreeTheme(Brightness.light),
          darkTheme: habitreeTheme(Brightness.dark),
          themeMode: switch (settings.theme) {
            AppTheme.system => ThemeMode.system,
            AppTheme.light => ThemeMode.light,
            AppTheme.dark => ThemeMode.dark,
          },
          builder: clearSystemBars,
          home: widget.home ?? _Gate(_home),
        );
      },
    ),
  );
}

/// Lets the app's own background show behind Android's status and navigation bars.
Widget clearSystemBars(BuildContext context, Widget? child) {
  final icons = switch (Theme.of(context).brightness) {
    Brightness.light => Brightness.dark,
    Brightness.dark => Brightness.light,
  };
  return AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    ),
    child: child!,
  );
}

/// Picks the first screen from what is saved.
class _Gate extends StatelessWidget {
  const _Gate(this.homeKey);
  final Key homeKey;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    if (!app.settings.onboarded) return const OnboardingScreen();
    final welcome = app.welcome;
    if (welcome != null) return WelcomeBackScreen(welcome: welcome);
    return HomeScreen(key: homeKey);
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late var _tab = widget.initialTab;

  void showToday() => setState(() => _tab = 0);

  Future<void> _settle() async {
    final app = context.app;
    final conflict = app.cloudConflict;
    if (conflict == null) return;
    final choice = await Navigator.of(context).push(
      MaterialPageRoute<KeepChoice>(
        builder: (_) => MergeScreen(incoming: conflict, source: MergeSource.cloud),
      ),
    );
    if (choice == null || !mounted || app.cloudConflict == null) return;
    await saved(context, app.resolveCloud(choice));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final l = context.l;
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: switch (_tab) {
          0 => const TodayScreen(),
          1 => const CalendarScreen(),
          2 => const StatisticsScreen(),
          _ => const SettingsScreen(),
        },
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (context.app.cloudConflict != null)
              Container(
                color: c.surfaceSoft,
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(child: Text(l.mergeWaiting, style: text(16, height: 1.3))),
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: _settle,
                      child: Text(l.mergeTitle),
                    ),
                  ],
                ),
              ),
            _NavBar(tab: _tab, onTab: (i) => setState(() => _tab = i)),
          ],
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.tab, required this.onTab});
  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final l = context.l;
    final tabs = [
      ('leaf', l.tabToday),
      ('cal', l.tabCalendar),
      ('bars', l.tabStatistics),
      ('sliders', l.tabSettings),
    ];
    return MediaQuery.withClampedTextScaling(
      // Four labels share the width, so they stop growing before they would be cut.
      maxScaleFactor: 1.3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
            child: Row(
              children: [
                for (final (i, (icon, label)) in tabs.indexed)
                  Expanded(
                    child: Semantics(
                      selected: i == tab,
                      button: true,
                      label: label,
                      excludeSemantics: true,
                      onTap: () => onTab(i),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => onTab(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 60,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: i == tab ? c.primarySoft : null,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: HbIcon(icon, size: 22, color: i == tab ? c.ink : c.inkMuted),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  style: text(
                                    13,
                                    weight: i == tab ? 700 : 500,
                                    color: i == tab ? c.ink : c.inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
