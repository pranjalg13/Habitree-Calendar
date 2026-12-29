import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app/controller.dart';
import 'app/outside.dart';
import 'data/settings.dart';
import 'data/store.dart';
import 'domain/day.dart';
import 'services/cloud.dart';
import 'services/files.dart';
import 'services/home_widget.dart';
import 'services/notifications.dart';
import 'services/safety_copies.dart';
import 'services/sounds.dart';
import 'ui/app.dart';
import 'ui/theme.dart';
import 'ui/widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15 always does this. Asking makes older versions look the same.
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Baloo2', 'Mukta']) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
    }
  });
  runApp(const _Start());
}

Future<Store> _openStore({bool shared = true}) async {
  final folder = await getApplicationSupportDirectory();
  await folder.create(recursive: true);
  return Store.open(databaseFactory, p.join(folder.path, 'habitree.db'), shared: shared);
}

Future<AppController> _controller(Store store) async => AppController(
  store: store,
  copies: SafetyCopies(Directory(p.join((await getApplicationSupportDirectory()).path, 'copies'))),
  account: GoogleAccount(),
);

/// Runs without a screen when a habit is ticked on the home screen widget.
@pragma('vm:entry-point')
Future<void> onWidgetTick(Uri? uri) async {
  final tick = WidgetTick.read(uri);
  if (tick == null) return;
  WidgetsFlutterBinding.ensureInitialized();
  // Its own connection, so closing it leaves the app's one alone if the app is open.
  final store = await _openStore(shared: false);
  final app = await _controller(store);
  try {
    await app.start(inBackground: true);
    await app.setDone(tick.habitId, done: tick.done, shownDay: Day(tick.day));
    // Also when nothing changed, because the widget may be showing an old day.
    await Outside(app: app, reminders: LocalReminders(), widget: AndroidHomeWidget()).update();
  } finally {
    app.dispose();
    await store.close();
  }
}

/// Opens the database before the first screen. If that fails, says so and offers to try
/// again, and never starts over with an empty tree.
class _Start extends StatefulWidget {
  const _Start();

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> {
  final _reminders = LocalReminders();
  final _files = PhoneFiles();
  late final _sounds = PhoneSounds(volume: () => (_app?.settings ?? const Settings()).soundVolume);
  AppController? _app;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    Store? store;
    try {
      store = await _openStore();
      final app = await _controller(store);
      await app.start();
      final outside = Outside(app: app, reminders: _reminders, widget: AndroidHomeWidget());
      app.onChanged = () => unawaited(outside.update());
      unawaited(outside.update());
      unawaited(
        HomeWidget.registerInteractivityCallback(onWidgetTick)
            .then((_) {}, onError: (Object e) => debugPrint('Widget ticks are off: $e')),
      );
      if (mounted) setState(() => _app = app);
    } catch (e, trace) {
      debugPrint('Could not open the data: $e\n$trace');
      await store?.close();
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    if (app != null) {
      return HabitreeApp(
        app: app,
        reminders: _reminders,
        files: _files,
        sounds: _sounds,
        addWidget: AndroidHomeWidget.add,
        openPage: (page) => launchUrl(page, mode: LaunchMode.externalApplication),
        widgetTaps: HomeWidget.widgetClicked,
      );
    }
    final l = wordsFor(AppLanguage.system);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: habitreeTheme(Brightness.light),
      darkTheme: habitreeTheme(Brightness.dark),
      builder: clearSystemBars,
      home: Scaffold(
        body: _failed
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(l.loadFailed, textAlign: TextAlign.center, style: text(18)),
                      const SizedBox(height: 24),
                      HbButton(
                        l.tryAgain,
                        onPressed: () {
                          setState(() => _failed = false);
                          _open();
                        },
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
