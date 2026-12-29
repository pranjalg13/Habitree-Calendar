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

Everything except the online backup works without any configuration. The build workflow also leaves an APK on each run, under Actions, for trying the app without a computer.

### Turn on sign-in and backup

People sign in with Google, and [Firebase](https://console.firebase.google.com/) keeps one backup per person in Firestore. Google is asked only who they are, not for access to Drive or anything else.

1. Create a Firebase project and add an **Android app** to it, with the package name `io.github.pranjalg13.habitree` and the SHA-1 of the key that signs your build. `cd android && ./gradlew signingReport` prints it. Debug, release and Play signing keys each need their own SHA-1 there.
2. Under **Authentication > Sign-in method**, turn on **Google**.
3. Under **Firestore Database**, create the `(default)` database in production mode. Its location cannot be changed later.
4. Copy `firestore.rules` from this repository into the **Rules** tab and publish. The rules let each person reach only their own backup.
5. Under **Project settings**, download `google-services.json` into `android/app/`. Do this last, because the file must list the Google sign-in client from step 2.

Then `flutter run` as usual. The file names your project and holds no secret, but git ignores it, so that a copy of this repository does not write into your project.

Signing in with a different account than last time asks before any habits are copied there. "Delete account and backup" in Settings removes the backup and the person's Firebase user. The tree on the phone stays.

Without the file, "Continue with Google" says that sign-in is not set up. A wrong SHA-1 often looks as if the person cancelled.

### The web pages

`website/` holds the home page, privacy policy, terms and account deletion page. Google Play and Google sign-in ask for them, and Settings links to the policy. Keep the policy true when the app starts to store something new.

```sh
cd website && firebase deploy --only hosting --project habitree-519216
```

### Make a release

`flutter build apk --release` signs with the debug key, for trying the app on your own phone.

`flutter build appbundle` makes the file for Google Play and signs it with your upload key. It reads `android/key.properties`, which git ignores:

```properties
storeFile=/Users/you/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Keep the key and its password backed up, and out of the repository. Raise the number after `+` in `version:` in `pubspec.yaml` before each new upload.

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
| `test/services` | Firestore requests and rules, widget contents, ticks from the widget, when sounds may play |
| `test/ui` | Every flow, both languages, large text, small and wide screens, tap sizes, contrast, screenshots |

The Firestore rules need the emulator, which needs Java. Without it, those two tests are skipped:

```sh
npx firebase-tools emulators:exec --only firestore --project demo-habitree \
  "flutter test test/services/cloud_store_test.dart"
```

Screenshots were made on Linux and can differ by a few pixels elsewhere.

`tool/device_check.py` walks through the real app on an emulator: first start, a tick that survives the app being killed, booked reminders, a delivered notification and the widget. The workflow in `.github/workflows/check.yml` runs it only when started by hand, under Actions, and keeps the pictures.

## Known limitations

- **Sign-in is tested against a stand-in, not a real account**, because it needs a Firebase project. The storage and its rules are tested against the Firestore emulator.
- Whoever owns the Firebase project can read the backups. They are encrypted on the way and on Google's disks, but not end to end.
- A backup is one document of at most 1 MiB, compressed. That is many years of habits.
- Backup runs when the app is open: a few seconds after a change, and when the app comes to the front. A tick made on the widget is uploaded the next time the app opens.
- Reminders are booked 21 days ahead. Opening the app or using the widget books more, so they stop for someone who does neither for three weeks. After a time zone change, they move to the new local time when the app is next opened.
- Android 14 and later do not allow exact alarms by default. Reminders can then arrive up to an hour late. The first start asks for this right after reminders are allowed, and opens the Android page with the switch. If it stays off, Settings offers it again. Some phone makers also stop apps in the background.
- The widget holds 14 days of content. After that it asks to be opened. It uses the phone's own font, because widgets cannot reliably use the app's.
- Only today can be ticked. Past days can be looked at but not changed.
- Settings stay on the phone. They are not part of a backup.
- The Hindi text needs a check by a fluent reader.
- Only Android is set up.

How it is built, and why, is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). The fonts, Baloo 2 and Mukta, are under the SIL Open Font License.
