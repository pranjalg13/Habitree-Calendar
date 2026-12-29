# Architecture

## The main idea

The app stores only what a person did: their habits, the days each one applies to, and what they ticked. Leaves, streaks and shields are never stored. They are worked out from those records every time, by `Ledger.build` in `lib/domain/ledger.dart`.

This is why a late sync, a deleted habit or an imported file cannot leave the numbers wrong. The same records, date and rules always give the same tree.

## Layers

| Folder | Holds | May use |
| --- | --- | --- |
| `lib/domain` | Rules, dates, merging, what to notify, what the widget shows, tree shape. Plain Dart. | Nothing |
| `lib/data` | SQLite storage and settings | domain |
| `lib/services` | Firebase, notifications, files, the Android widget. Each is behind an interface, so tests can replace it. | domain, data |
| `lib/app` | `AppController`, the only thing that changes state, and `Outside`, which keeps reminders and the widget in step | all of the above |
| `lib/ui` | Screens, the theme and the drawing of the tree | all of the above |

`AppController` is a `ChangeNotifier` that screens read through `HabitreeScope`. One controller with a few dozen records does not need a state management package.

A tick goes like this: the controller updates its records and builds a new ledger, so the screen changes at once. It then saves. If saving fails, it reloads what is really on disk and the screen says so. After each change, `Outside` books reminders again and redraws the widget, and a sync starts four seconds later if someone is signed in.

## Data model

```
Habit(id, name, note, kind, icon, color, reminderMinutes, position, deleted, updatedAt)
ScheduleVersion(habitId, from, weekdays, active, updatedAt)
Completion(habitId, day, done, updatedAt)
Snapshot(treeId, habits, schedules, completions)
```

- **Dates** are `Day`, the number of days since 1970-01-01 on the local calendar. No rule uses a time or a zone, so daylight saving and travel cannot create or lose a day.
- **Schedules have versions.** Changing a habit's weekdays adds a version from today. Past days keep the schedule they had. Archiving is a version with `active` off.
- **Deleting** keeps a marker, so that another device cannot bring the habit back. The habit leaves the whole history, and the app warns about that and suggests archiving.
- **Unticking** saves `done: false`, so that it can win over an older tick from another device.

## Sync

`CloudStore` has three operations: read the backup, write it and delete it. `FirestoreStore` implements them with one document per person, `users/<uid>`, which holds the whole backup compressed. One sync costs one read and at most one write. It talks to Firestore's web API, so the app does not carry Firestore's own offline database next to its own.

A write names the version that was read. If another phone wrote in between, Firestore refuses it, and the sync reads and merges again, up to three times. `firestore.rules` lets each person reach only their own document.

`mergeSnapshots` joins two histories record by record. The newer `updatedAt` wins. The order does not matter and repeating it changes nothing, so devices end up the same however they take turns. An edit is always stamped later than the version it changes, even if another device's clock runs fast.

Each tree has a `treeId`. Two devices with the same id merge silently. When the ids differ and both sides have habits, nothing is touched until the person chooses to combine both, keep this phone or use the backup. Both sides are first saved as files on the phone. The last six copies are kept, and "Import from a file" can bring them back.

Combining two unrelated trees keeps every habit from both. Two habits with the same name stay separate, because the app cannot know that they are the same.

Signing out stops syncing and removes nothing. The phone remembers the last account it synced with. If someone then signs in with another one, the habits go there only after a yes, or after the choice between two different trees. No sync runs while the account changes, because Firebase only knows the current one.

Deleting goes in this order: wait for a running sync, ask for the account once more, delete the document, delete the Firebase user, sign out. If deleting the document fails, the person stays signed in. If only deleting the user fails, they are told how to finish. Another phone may hold a proof of sign-in that works for up to an hour longer, so a new document is only ever made with a fresh one. A deleted user cannot get that, so no old phone brings the backup back.

When Firestore refuses a token, `FirestoreStore` tries once more with a new one. If that is refused too, or Firebase no longer knows the user, the state is `SyncState.ended` and Settings offers to sign in again. Any other failure is tried again at the next sync.

## Reminders

`planNotices` lists every notification that should be waiting now, assuming nothing else gets ticked. It runs after every change, so a finished habit loses today's reminder. `LocalReminders` makes Android's list match the plan. Only the first morning after a missed day gets a note.

Titles are neutral by default and name a habit only if the person turns that on.

## The home screen widget

Android draws widgets without starting the app, so the app prepares 14 days of ready-made text, and `HabitreeWidget.kt` picks the entry for today's date. It redraws after midnight and when the clock or time zone changes. Habit names are left out of that text completely unless the person allows them.

Ticking on the widget starts `onWidgetTick` in the background with its own database connection. The tap says "done" or "not done" rather than "switch", so a double tap does no harm, and it carries its date, so an old widget cannot tick the wrong day.

## The tree

`TreeShape.withLeaves(n)` always draws the same tree for the same number. The crown is filled in a sunflower spiral, and branches grow out to reach the leaves, so each point is one more leaf in its own place. The method comes from the design files, and a test compares every leaf with them.

## Movement and sound on Today

`LivingTree` draws the scene at the top of Today. `_Wind` holds its clock and what has happened in it: a gust, a leaf that opened, a leaf that fell. `paintTree` asks it where each part of the tree is, so a moving tree and a still one share one drawing. The scene stands still if the person turns it off or Android's animations are off. It also stops when another page covers it.

A sound follows a tap, never a change in the records, so a sync or a tick on the widget is silent. `PhoneSounds` decides whether anything may be heard:

- Nothing plays while the ringer is on silent or vibrate, or while Do Not Disturb blocks media. An ordinary Do Not Disturb lets the sounds through, like other media. `MainActivity` tells the app how the phone is set. Tapping the tree on a quiet phone says why.
- Sounds mix with other apps instead of pausing them. The person sets their volume in Settings, on top of the phone's media volume.
- Nothing plays in the background.

The files in `assets/sounds` are made by `tool/sounds`, from sine waves and noise. Nothing is recorded, so there is no licence to follow.

## Decisions the specification left open

- A new habit counts from the day it is added.
- A partly done day costs a leaf, like a missed one.
- Points stop at 365. A miss on a full tree still costs a leaf, which can grow back.
- A shield is used automatically on the first incomplete day, and that day adds nothing to the streak.
- A month's shield can be used from the first of the next month. With three already held, none is added.
- The completion rate is complete days divided by scheduled days that are over. Today counts once it is complete.
- Android's automatic backup is off, because the app says that data stays on the phone unless the person chooses otherwise.
