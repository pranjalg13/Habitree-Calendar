import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/app/controller.dart';
import 'package:habitree/data/settings.dart';
import 'package:habitree/services/cloud.dart';
import 'package:habitree/ui/app.dart';
import 'package:habitree/ui/screens/import.dart';
import 'package:material_ui/material_ui.dart';

import '../app_helpers.dart';
import 'ui_helpers.dart';

const first = 'someone@example.com', second = 'other@example.com';

void main() {
  setUpAll(loadFonts);

  const settingsTab = HomeScreen(initialTab: 3);

  /// Signed in and synced with the first account.
  Future<Phone> signedIn(
    WidgetTester t,
    FakeCloud cloud, {
    Widget home = settingsTab,
    Settings settings = const Settings(onboarded: true, language: AppLanguage.en),
    Size size = const Size(390, 844),
    double textScale = 1,
    Future<void> Function(Device)? then,
  }) => launch(
    t,
    data: sampleData(),
    cloud: cloud,
    home: home,
    settings: settings,
    size: size,
    textScale: textScale,
    before: (device) async {
      await device.app.signIn();
      await then?.call(device);
    },
  );

  group('another account', () {
    late FakeCloud otherCloud;
    Future<void> switched(Device device) async {
      await device.app.signOut();
      device.account
        ..email = second
        ..others[second] = otherCloud;
    }

    setUp(() => otherCloud = FakeCloud());

    for (final (name, home) in [('Settings', settingsTab), ('Import', const ImportScreen())]) {
      testWidgets('from $name, names both and copies only after a yes', (t) async {
        final phone = await signedIn(t, FakeCloud(), home: home, then: switched);
        final app = phone.device.app;
        final question = find.text('Copy your habits to this account?');
        await t.ensureVisible(find.text('Continue with Google'));
        await t.tap(find.text('Continue with Google'));
        await _until(t, () => question.evaluate().isNotEmpty);
        expect(find.textContaining(first), findsOneWidget);
        expect(find.textContaining(second), findsOneWidget);
        await t.tap(find.text('Cancel'));
        await settle(t, until: () => phone.device.account.current == null);
        expect(app.syncState, SyncState.off);
        expect(otherCloud.writes, 0);
        await t.tap(find.text('Continue with Google'));
        await _until(t, () => question.evaluate().isNotEmpty);
        await t.tap(find.text('Copy habits'));
        await settle(t, until: () => otherCloud.writes == 1);
        expect(app.settings.account, second);
      });
    }
  });

  group('Delete account and backup', () {
    final action = find.text('Delete account and backup');

    testWidgets('asks first, then keeps the tree on the phone', (t) async {
      final cloud = FakeCloud();
      final phone = await signedIn(t, cloud);
      await tapOn(t, action);
      expect(find.textContaining('The tree on this phone stays'), findsOneWidget);
      await tapOn(t, find.text('Cancel'));
      expect(cloud.backup, isNotNull);
      await tapOn(t, action);
      await tapOn(t, find.text('Delete'));
      expect(cloud.backup, isNull);
      expect(find.textContaining('Account and backup deleted'), findsOneWidget);
      expect(find.text('Not backed up'), findsOneWidget);
      expect(action, findsNothing);
      expect(phone.device.app.activeHabits.length, 5);
    });

    testWidgets('says when it did not finish', (t) async {
      final cloud = FakeCloud()..failDelete = StateError('offline');
      await signedIn(t, cloud);
      await tapOn(t, action);
      await tapOn(t, find.text('Delete'));
      expect(find.textContaining('Deleting did not finish'), findsOneWidget);
      expect(find.text('Backed up with Google'), findsOneWidget);
    });

    testWidgets('says how to finish if the account is left', (t) async {
      await signedIn(
        t,
        FakeCloud(),
        then: (device) async => device.account.failDeleteUser = StateError('offline'),
      );
      await tapOn(t, action);
      await tapOn(t, find.text('Delete'));
      expect(find.textContaining('name and email are still saved'), findsOneWidget);
      await tapOn(t, find.text('OK'));
      expect(find.text('Not backed up'), findsOneWidget);
    });
  });

  group('ended access', () {
    Future<void> ended(Device device) async {
      device.account.cloud.failRead = const CloudAccessEnded();
      await device.app.sync();
    }

    testWidgets('Settings offers to sign in again', (t) async {
      final cloud = FakeCloud();
      await signedIn(t, cloud, then: ended);
      expect(find.text('Backup has stopped'), findsOneWidget);
      expect(find.textContaining('Your progress is safe on this phone'), findsOneWidget);
      expect(find.text('Sync now'), findsNothing);
      cloud.failRead = null;
      await tapOn(t, find.text('Sign in again'));
      expect(find.text('Backed up with Google'), findsOneWidget);
      expect(find.text('Sync now'), findsOneWidget);
    });

    testWidgets('Import offers it too, and says if it did not help', (t) async {
      await signedIn(t, FakeCloud(), home: const ImportScreen(), then: ended);
      await tapOn(t, find.text('Sign in again'));
      expect(find.textContaining('sign-in no longer works'), findsOneWidget);
    });

    for (final language in [AppLanguage.en, AppLanguage.hi]) {
      testWidgets('fits a small phone with double text, ${language.name}', (t) async {
        await signedIn(
          t,
          FakeCloud(),
          settings: Settings(onboarded: true, language: language),
          size: const Size(320, 568),
          textScale: 2,
          then: ended,
        );
        final delete = language == AppLanguage.en
            ? 'Delete account and backup'
            : 'खाता और बैकअप मिटाएँ';
        await tapOn(t, find.text(delete));
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });
}

/// Waits for [done] while a button behind a dialog still shows that it is busy.
Future<void> _until(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 1000 && !done(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3)));
    await t.pump(const Duration(milliseconds: 16));
  }
  await t.pump(const Duration(milliseconds: 500));
}
