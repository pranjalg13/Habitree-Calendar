# Habitree: Daily Habit Tracker

An Android app, built with Flutter, that grows a tree through daily habits. Each complete day adds one leaf, and 365 leaves make a mature tree.

<p>
<img src="test/ui/goldens/today.png" width="24%" alt="Today: a sapling and five habits">
<img src="test/ui/goldens/calendar.png" width="24%" alt="Calendar: a shape for each kind of day">
<img src="test/ui/goldens/statistics.png" width="24%" alt="Statistics: streak, rate and months">
<img src="test/ui/goldens/today_hindi.png" width="24%" alt="Today in Hindi">
</p>

## The rules

| Day | Tree | Streak |
| --- | --- | --- |
| Every scheduled habit done | One leaf grows, up to 365 | Grows by one |
| Some or none done | One leaf falls, never below 0 | Starts again |
| Not complete, but you hold a shield | Nothing changes, one shield is used | Stays |
| Nothing scheduled | Nothing changes | Stays |

A calendar month with at least 20 complete days earns a shield on the first of the next month. You can hold three. Today never costs a leaf until it is over.

Stages: seed 0, sprout 1 to 14, seedling 15 to 59, sapling 60 to 149, young tree 150 to 364, mature tree 365. All of these numbers are in `lib/domain/rules.dart`.

## Set up

You need Flutter 3.50.4 or later on the stable channel, and the Android SDK (platform 37).

```sh
flutter pub get
flutter run
```

Everything except Google backup works without any configuration. The build workflow also leaves an APK on each run, under Actions, for trying the app without a computer.

### Turn on Google backup

Backups go into a hidden folder in the person's own Google Drive that only this app can read (the `drive.appdata` scope). There is no server.

1. In [Google Cloud Console](https://console.cloud.google.com/), create a project and enable the **Google Drive API**.
2. Set up the OAuth consent screen and add the scope `https://www.googleapis.com/auth/drive.appdata`. While the screen is in testing, add each tester's account.
3. Create an OAuth client of type **Android**, with the package name `io.github.pranjalg13.habitree` and the SHA-1 of the key that signs your build. `cd android && ./gradlew signingReport` prints it. Debug, release and Play signing keys each need their own client.
4. Create a second OAuth client of type **Web application**. Its client ID identifies the app and is not a secret. Do not put the client *secret* anywhere in the app or this repository.
5. Pass the web client ID when you build:

```sh
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-abc.apps.googleusercontent.com
```

Signing in with a different account than last time asks before any habits are copied there. "Delete Google backup" in Settings removes the backup, ends the app's access to the account and signs out. The tree on the phone stays.

Without the client ID, "Continue with Google" says that sign-in is not set up. A wrong SHA-1 or client ID often looks as if the person cancelled.

### Make a release

`flutter build apk --release` signs with the debug key for now. Before publishing, create your own key, add a signing config in `android/app/build.gradle.kts`, and keep the key and its passwords out of the repository.

## Tests

```sh
flutter test                          # everything
flutter test --exclude-tags golden    # without the screenshots
flutter test --tags golden --update-goldens
```

| Folder | Covers |
| --- | --- |
| `test/domain` | Dates, schedules, growth, streaks, shields, merging, reminder planning, tree shape |
| `test/data` | Saving, restarts, midnight, sync between two devices, conflicts, failures |
| `test/services` | Google Drive requests, widget contents, ticks from the widget, when sounds may play |
| `test/ui` | Every flow, both languages, large text, small and wide screens, tap sizes, contrast, screenshots |

Screenshots were made on Linux and can differ by a few pixels elsewhere.

`tool/device_check.py` walks through the real app on an emulator: first start, a tick that survives the app being killed, booked reminders, a delivered notification and the widget. The workflow in `.github/workflows/check.yml` runs it only when started by hand, under Actions, and keeps the pictures.

## Known limitations

- **Google backup is tested against a stand-in, not a real account**, because it needs the client IDs above.
- Backup runs when the app is open: a few seconds after a change, and when the app comes to the front. A tick made on the widget is uploaded the next time the app opens.
- Reminders are booked 21 days ahead. Opening the app or using the widget books more, so they stop for someone who does neither for three weeks. After a time zone change, they move to the new local time when the app is next opened.
- Android 14 and later do not allow exact alarms by default. Reminders can then arrive up to an hour late. The first start asks for this right after reminders are allowed, and opens the Android page with the switch. If it stays off, Settings offers it again. Some phone makers also stop apps in the background.
- The widget holds 14 days of content. After that it asks to be opened. It uses the phone's own font, because widgets cannot reliably use the app's.
- Only today can be ticked. Past days can be looked at but not changed.
- Settings stay on the phone. They are not part of a backup.
- The Hindi text needs a check by a fluent reader.
- Only Android is set up.

How it is built, and why, is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). The fonts, Baloo 2 and Mukta, are under the SIL Open Font License.
