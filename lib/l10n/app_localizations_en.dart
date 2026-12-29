// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Habitree';

  @override
  String get tabToday => 'Today';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabStatistics => 'Statistics';

  @override
  String get tabSettings => 'Settings';

  @override
  String get stageSeed => 'Seed';

  @override
  String get stageSprout => 'Sprout';

  @override
  String get stageSeedling => 'Seedling';

  @override
  String get stageSapling => 'Sapling';

  @override
  String get stageYoungTree => 'Young tree';

  @override
  String get stageMatureTree => 'Mature tree';

  @override
  String get addHabit => 'Add a habit';

  @override
  String get seeAllHabits => 'See all habits';

  @override
  String get avoid => 'Avoid';

  @override
  String get statusComplete => 'Complete';

  @override
  String get statusPartial => 'Partly done';

  @override
  String get statusMissed => 'Missed';

  @override
  String get statusShielded => 'Shielded';

  @override
  String get statusRest => 'Rest day';

  @override
  String get dayComplete => 'Complete. One leaf grew.';

  @override
  String get dayCompleteMature => 'Complete. Your tree is fully grown.';

  @override
  String get dayPartial => 'Partly done. One leaf fell.';

  @override
  String get dayMissed => 'Missed. One leaf fell.';

  @override
  String get dayMissedNoLeaf => 'Not finished. There was no leaf to lose.';

  @override
  String get dayShielded => 'A shield protected this day.';

  @override
  String get dayRest => 'Rest day. Nothing scheduled.';

  @override
  String get dayOpen => 'Today, still open.';

  @override
  String get dayFuture => 'Not here yet.';

  @override
  String get dayBeforeStart => 'Before you planted your seed.';

  @override
  String get done => 'Done';

  @override
  String get notDone => 'Not done';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get daysInARow => 'days in a row';

  @override
  String get completionRate => 'Completion rate';

  @override
  String get successfulDays => 'Successful days';

  @override
  String get leavesOnTree => 'Leaves on your tree';

  @override
  String get completeDaysByMonth => 'Complete days each month';

  @override
  String get shieldsTitle => 'Shields';

  @override
  String get howTheyWork => 'How they work';

  @override
  String get shieldUsed => 'Protected your streak';

  @override
  String get shieldEarned => 'Shield earned';

  @override
  String get growthTitle => 'How your tree grows';

  @override
  String get whatEachDayDoes => 'What each day does';

  @override
  String get ruleCompleteTitle => 'Finish every habit due today';

  @override
  String get ruleCompleteBody => 'Your tree gets one leaf.';

  @override
  String get ruleMissedTitle => 'Miss some or all of them';

  @override
  String get ruleMissedBody => 'One leaf falls. You never go below zero.';

  @override
  String get ruleShieldTitle => 'Hold a shield when you miss';

  @override
  String get ruleShieldBody => 'It is used for you. No leaf falls and your streak stays.';

  @override
  String get ruleRestTitle => 'Have nothing scheduled';

  @override
  String get ruleRestBody => 'That is a rest day. Nothing changes.';

  @override
  String get earningShields => 'Earning shields.';

  @override
  String get startToday => 'Start today';

  @override
  String get goToToday => 'Go to today';

  @override
  String get newHabit => 'New habit';

  @override
  String get editHabit => 'Edit habit';

  @override
  String get kindBuild => 'Something to do';

  @override
  String get kindAvoid => 'Something to avoid';

  @override
  String get name => 'Name';

  @override
  String get note => 'Note';

  @override
  String get optional => '(optional)';

  @override
  String get nameHint => 'Morning walk';

  @override
  String get noteHint => 'Anything that helps you remember';

  @override
  String get iconAndColor => 'Icon and color';

  @override
  String get repeat => 'Repeat';

  @override
  String get everyDay => 'Every day';

  @override
  String get pickADay => 'Pick at least one day';

  @override
  String get reminder => 'Reminder';

  @override
  String get onlyThisHabit => 'Only for this habit';

  @override
  String get saveHabit => 'Save habit';

  @override
  String get nameNeeded => 'Give your habit a name';

  @override
  String get allHabits => 'All habits';

  @override
  String get archived => 'Archived';

  @override
  String get noHabits => 'No habits yet';

  @override
  String get noHabitsBody => 'Add one small thing to start growing your tree.';

  @override
  String get restore => 'Restore';

  @override
  String get edit => 'Edit';

  @override
  String get archive => 'Archive';

  @override
  String get archiveBody => 'Stops from today. Past days stay as they are.';

  @override
  String get delete => 'Delete';

  @override
  String get deleteBody => 'Asks first, then recounts your history.';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get back => 'Back';

  @override
  String get welcomeTitle => 'Grow a tree, one good day at a time.';

  @override
  String get plantSeed => 'Plant my seed';

  @override
  String get restoreBackup => 'Restore a backup';

  @override
  String get next => 'Next';

  @override
  String get rulesTitle => 'One day, one leaf.';

  @override
  String get rulesBody => 'That is the whole idea. Here is how each kind of day plays out.';

  @override
  String get introDoneTitle => 'Everything done';

  @override
  String get introDoneBody => 'Your tree gets a new leaf.';

  @override
  String get introMissTitle => 'A missed day';

  @override
  String get introMissBody => 'One leaf falls. The rest of your tree stays.';

  @override
  String get introShieldTitle => 'A shielded day';

  @override
  String get introRestTitle => 'A rest day';

  @override
  String get introRestBody => 'Nothing scheduled, so nothing changes.';

  @override
  String get firstHabitTitle => 'What will you start with?';

  @override
  String get firstHabitBody => 'One small thing is plenty. You can add more later.';

  @override
  String get remindMeAt => 'Remind me at';

  @override
  String get suggestWalk => 'Morning walk';

  @override
  String get suggestRead => 'Read 10 pages';

  @override
  String get suggestMeditate => 'Meditate';

  @override
  String get suggestSugar => 'No sugar in tea';

  @override
  String get remindersBody =>
      'Android will ask for your permission next. This is what a reminder looks like:';

  @override
  String get remindersPrivacy =>
      'Habit names stay off your lock screen unless you choose to show them in Settings.';

  @override
  String get allowReminders => 'Allow reminders';

  @override
  String get notNow => 'Not now';

  @override
  String onTimeTitle(String time) {
    return 'Should reminders come right at $time?';
  }

  @override
  String get onTimeBody =>
      'To save battery, Android may hold them back for up to an hour unless you allow exact times.';

  @override
  String get onTimeHow => 'Android opens a page with one switch. Turn it on, then come back here.';

  @override
  String get onTimeAllow => 'Allow exact times';

  @override
  String get onTimeLater =>
      'Reminders may come up to an hour late. You can change this in Settings.';

  @override
  String get accountTitle => 'You do not need an account.';

  @override
  String get accountBody => 'Habitree works fully on this phone, even offline.';

  @override
  String get onThisPhone => 'On this phone';

  @override
  String get onThisPhoneBody =>
      'Private to you. If you lose the phone, you lose the tree, unless you export it.';

  @override
  String get withGoogle => 'Backed up with Google';

  @override
  String get withGoogleBody => 'Adds a cloud copy and syncs your other devices.';

  @override
  String get keepOnPhone => 'Keep it on this phone';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get notBackedUp => 'Not backed up';

  @override
  String get notBackedUpBody => 'Everything is saved on this phone only.';

  @override
  String get backedUp => 'Backed up with Google';

  @override
  String get syncing => 'Syncing…';

  @override
  String get syncFailed => 'Could not sync. Your progress is safe on this phone.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get signOut => 'Sign out';

  @override
  String get signedOut => 'Signed out. Your tree is still on this phone.';

  @override
  String get backupStopped => 'Backup has stopped';

  @override
  String get accessEnded => 'Your sign-in no longer works. Your progress is safe on this phone.';

  @override
  String get signInAgain => 'Sign in again';

  @override
  String get deleteBackup => 'Delete account and backup';

  @override
  String get deleteBackupTitle => 'Delete your account and backup?';

  @override
  String get deleteBackupDone => 'Account and backup deleted. Your tree is still on this phone.';

  @override
  String get deleteBackupFailed =>
      'Deleting did not finish. Your backup may still be online, and you are still signed in.';

  @override
  String get userLeftTitle => 'One step is left';

  @override
  String get userLeftBody =>
      'Your backup is deleted and you are signed out, but your name and email are still saved with Habitree. To remove them too, sign in again and delete once more.';

  @override
  String get copyHabitsTitle => 'Copy your habits to this account?';

  @override
  String get copyHabits => 'Copy habits';

  @override
  String get signInFailed => 'Google sign-in did not finish. Nothing was changed.';

  @override
  String get signInNotSetUp => 'Google sign-in is not set up in this version of the app.';

  @override
  String get language => 'Language';

  @override
  String get deviceLanguage => 'Device language';

  @override
  String get reminders => 'Reminders';

  @override
  String get eveningReminder => 'Evening reminder';

  @override
  String get afterMissed => 'After a missed or shielded day';

  @override
  String get afterMissedBody => 'A short note the next morning';

  @override
  String get remindersBlocked => 'Reminders are turned off for Habitree on this phone.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get remindersLate => 'Android may deliver reminders up to an hour late.';

  @override
  String get allowOnTime => 'Fix';

  @override
  String get addWidget => 'Add the widget to the home screen';

  @override
  String get addWidgetByHand =>
      'Hold an empty spot on your home screen, then choose Widgets and Habitree.';

  @override
  String get privacy => 'Privacy';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String pageNotOpened(String address) {
    return 'No browser could open the page. The address is $address.';
  }

  @override
  String get namesInNotifications => 'Show habit names in notifications';

  @override
  String get namesInNotificationsOff => 'Off, so names stay off your lock screen';

  @override
  String get namesInNotificationsOn => 'On, so names can appear on your lock screen';

  @override
  String get namesOnWidget => 'Show habit names on the widget';

  @override
  String get namesOnWidgetOff => 'Off, so the widget shows counts only';

  @override
  String get namesOnWidgetOn => 'On, so you can tick habits from the widget';

  @override
  String get treePage => 'Tree page';

  @override
  String get movingScene => 'Moving scene';

  @override
  String get movingSceneBody => 'The tree sways, with birds, or fireflies in the dark theme';

  @override
  String get sounds => 'Sounds';

  @override
  String get soundsBody => 'When you tick a habit or tap the tree. Never on silent.';

  @override
  String get quietSilent => 'Your phone is on silent or vibrate, so the tree is quiet too.';

  @override
  String get quietDoNotDisturb =>
      'Do Not Disturb is blocking all media on your phone, so the tree is quiet too.';

  @override
  String get quietVolume => 'Your phone\'s media volume is all the way down.';

  @override
  String get soundVolume => 'Sound volume';

  @override
  String get yourTreeAndData => 'Your tree and data';

  @override
  String get howGrowthWorks => 'How growth and shields work';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'Same as device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get exportData => 'Export my data';

  @override
  String get exportToPhone => 'Save to this phone';

  @override
  String get exportShare => 'Send to another app';

  @override
  String get exported => 'Saved. You can bring it back with \"Import from a file\".';

  @override
  String get importData => 'Import from a file';

  @override
  String get importBadFile =>
      'That file is not a Habitree backup, or it is damaged. Nothing was changed.';

  @override
  String get importNewer =>
      'That backup was made by a newer version of Habitree. Update the app, then try again.';

  @override
  String get imported => 'Your backup is in place.';

  @override
  String get chooseFile => 'Choose a file';

  @override
  String get savedCopies => 'Copies saved on this phone';

  @override
  String get savedCopiesNone =>
      'Habitree saves a copy here before it replaces or combines anything.';

  @override
  String get mergeTitle => 'Choose what to keep';

  @override
  String get mergeBodyCloud =>
      'Your backup already has a tree in it. Nothing changes until you choose.';

  @override
  String get mergeBodyFile =>
      'This file has a tree in it, and so does your phone. Nothing changes until you choose.';

  @override
  String get thisPhone => 'This phone';

  @override
  String get googleBackup => 'Google backup';

  @override
  String get backupFile => 'Backup file';

  @override
  String get combineBoth => 'Combine both';

  @override
  String get useThisPhone => 'Use this phone';

  @override
  String get useBackup => 'Use the backup';

  @override
  String get mergeSafety => 'We save a file of both trees first, so you can go back.';

  @override
  String get awayTitle => 'Good to see you again.';

  @override
  String get saveFailed => 'That did not save. Please try again.';

  @override
  String get loadFailed => 'Habitree could not open your data. It has not been changed.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get noticeHabitTitle => 'Time for a habit';

  @override
  String get noticeHabitBody => 'A small step for your tree.';

  @override
  String get noticeEveningBody => 'There is still time before the day ends.';

  @override
  String get noticeShieldUsedTitle => 'A shield covered yesterday';

  @override
  String get noticeShieldEarnedTitle => 'You earned a shield';

  @override
  String get noticeLeafTitle => 'One leaf fell yesterday';

  @override
  String get noticeMissedTitle => 'A new day for your tree';

  @override
  String get channelReminders => 'Habit reminders';

  @override
  String get channelProgress => 'Tree and shield news';

  @override
  String get widgetSeeAll => 'See all in Today';

  @override
  String get widgetRest => 'Rest day';

  @override
  String get widgetOpen => 'Open Habitree to begin';

  @override
  String get restToday => 'A rest day';

  @override
  String get restTodayBody => 'Nothing is scheduled today. Your tree and streak stay as they are.';

  @override
  String get msgFresh => 'A fresh day. Start with whichever is easiest.';

  @override
  String get msgAlmost => 'One more and today\'s leaf opens.';

  @override
  String get msgAllDone => 'All done. Today\'s leaf just opened.';

  @override
  String get msgAllDoneMature => 'All done. Your tree is fully grown.';

  @override
  String get optionsColorRust => 'Rust';

  @override
  String get optionsColorTeal => 'Teal';

  @override
  String get optionsColorRose => 'Rose';

  @override
  String get optionsColorOlive => 'Olive';

  @override
  String get optionsColorViolet => 'Violet';

  @override
  String get optionsColorLeaf => 'Leaf green';

  @override
  String leavesOf(int count, int goal) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'leaves', one: 'leaf');
    return '$_temp0\nof $goal';
  }

  @override
  String get dayStreak => 'day streak';

  @override
  String shieldsOf(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'shields',
      one: 'shield',
    );
    return '$_temp0\nof $max';
  }

  @override
  String habitsCompleted(int done, int total) {
    return '$done of $total habits completed';
  }

  @override
  String msgMore(int count) {
    return '$count more and today\'s leaf opens.';
  }

  @override
  String treeLabel(String stage, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leaves',
      one: '1 leaf',
    );
    return 'Your tree: $stage, $_temp0';
  }

  @override
  String longestStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your longest streak is $count days.',
      one: 'Your longest streak is 1 day.',
    );
    return '$_temp0';
  }

  @override
  String xOfY(int x, int y) {
    return '$x of $y';
  }

  @override
  String reachLine(int days) {
    return 'Reach the dashed line, $days days, to earn a shield.';
  }

  @override
  String shieldOnTheWay(String month) {
    return '$month\'s shield is earned';
  }

  @override
  String shieldProgress(int count, int days) {
    return '$count of $days days towards the next one';
  }

  @override
  String arrives(String date) {
    return 'Arrives $date';
  }

  @override
  String monthBar(String month, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count complete days',
      one: '1 complete day',
    );
    return '$month: $_temp0';
  }

  @override
  String leavesRange(int from, int to) {
    return '$from to $to';
  }

  @override
  String leavesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leaves',
      one: '1 leaf',
    );
    return '$_temp0';
  }

  @override
  String youAreHere(int count) {
    return '$count, you are here';
  }

  @override
  String earningShieldsBody(int days, int max) {
    return 'Complete at least $days scheduled days in a month and one shield arrives when the month ends. You can hold $max.';
  }

  @override
  String introShieldBody(int days) {
    return 'Complete $days days in a month to earn a shield. It covers a miss for you.';
  }

  @override
  String welcomeBody(int goal) {
    return 'Finish the day\'s habits and your tree gets a leaf. At $goal leaves, it is fully grown.';
  }

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String daysAWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days a week',
      one: '1 day a week',
    );
    return '$_temp0';
  }

  @override
  String everyDayBut(String day) {
    return 'Every day but $day';
  }

  @override
  String stoppedOn(String date) {
    return 'Stopped $date';
  }

  @override
  String optionsFor(String name) {
    return 'Options for $name';
  }

  @override
  String deleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteWarning =>
      'It is removed from every past day too, so your leaves and streak will be recounted. To keep your history, archive it instead.';

  @override
  String remindersTitle(String time) {
    return 'May we remind you at $time?';
  }

  @override
  String get remindersTitlePlain => 'May we remind you?';

  @override
  String reminderAt(String time) {
    return 'Reminder time, $time';
  }

  @override
  String eveningReminderBody(String time) {
    return '$time, only if habits are left';
  }

  @override
  String copyHabitsBody(String from, String to) {
    return 'This phone was last backed up to $from. If you continue, its habits are copied to the backup of $to.';
  }

  @override
  String deleteBackupBody(String email) {
    return 'This deletes the backup and the Habitree account of $email. Google will ask you to choose the account once more. Your other phones stop syncing. The tree on this phone stays.';
  }

  @override
  String lastSynced(String email, String when) {
    return '$email\nLast synced $when';
  }

  @override
  String mergeSummary(int leaves, int habits) {
    String _temp0 = intl.Intl.pluralLogic(
      leaves,
      locale: localeName,
      other: '$leaves leaves',
      one: '1 leaf',
    );
    String _temp1 = intl.Intl.pluralLogic(
      habits,
      locale: localeName,
      other: '$habits habits',
      one: '1 habit',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String sinceDate(String date) {
    return 'Since $date';
  }

  @override
  String lastRecordDate(String date) {
    return 'Last used $date';
  }

  @override
  String combineBothBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You would have $count leaves.',
      one: 'You would have 1 leaf.',
    );
    return 'Keeps every habit and every day, then recounts your leaves from the full history. $_temp0';
  }

  @override
  String useThisPhoneCloud(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Replaces the backup with your $count leaves.',
      one: 'Replaces the backup with your 1 leaf.',
    );
    return '$_temp0';
  }

  @override
  String get useThisPhoneFile => 'Leaves everything here as it is.';

  @override
  String useBackupBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Replaces this phone with the $count leaves.',
      one: 'Replaces this phone with the 1 leaf.',
    );
    return '$_temp0';
  }

  @override
  String missPartialTitle(int done, int total) {
    return '$done of $total still counts for something.';
  }

  @override
  String get missTitle => 'Today is a fresh start.';

  @override
  String missPartialBody(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other:
          'Yesterday was partly done, so one leaf fell. The other $left are right where you left them.',
      one: 'Yesterday was partly done, so one leaf fell. The other one is right where you left it.',
      zero: 'Yesterday was partly done, so one leaf fell.',
    );
    return '$_temp0';
  }

  @override
  String missBody(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other:
          'Yesterday slipped by, so one leaf fell. The other $left are right where you left them.',
      one: 'Yesterday slipped by, so one leaf fell. The other one is right where you left it.',
      zero: 'Yesterday slipped by, so one leaf fell.',
    );
    return '$_temp0';
  }

  @override
  String get missNoLeafBody => 'Yesterday was not finished, but there was no leaf to lose.';

  @override
  String newStreak(int best) {
    String _temp0 = intl.Intl.pluralLogic(
      best,
      locale: localeName,
      other: 'A new streak can start today. Your longest, $best days, stays on record.',
      one: 'A new streak can start today. Your longest, 1 day, stays on record.',
      zero: 'A new streak can start today.',
    );
    return '$_temp0';
  }

  @override
  String get shieldTitle => 'A shield looked after yesterday.';

  @override
  String shieldBody(int streak) {
    return 'No leaf fell, and your $streak-day streak is still going.';
  }

  @override
  String shieldLeft(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count shields left.',
      one: 'You have 1 shield left.',
      zero: 'That was your last shield. Complete $days days in a month to earn the next one.',
    );
    return '$_temp0';
  }

  @override
  String awayBody(int fell, int left) {
    String _temp0 = intl.Intl.pluralLogic(
      fell,
      locale: localeName,
      other: 'While you were away, $fell leaves fell.',
      one: 'While you were away, 1 leaf fell.',
      zero: 'No leaves fell while you were away.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left are still on your tree.',
      one: '1 is still on your tree.',
      zero: 'Your seed is ready to grow again.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String awayShields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shields were used.',
      one: '1 shield was used.',
    );
    return '$_temp0';
  }

  @override
  String noticeEveningTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habits left today',
      two: 'Two habits left today',
      one: 'One habit left today',
    );
    return '$_temp0';
  }

  @override
  String noticeLeafBody(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Your other $left are fine. Today is a fresh start.',
      one: 'Your other leaf is fine. Today is a fresh start.',
      zero: 'Today is a fresh start.',
    );
    return '$_temp0';
  }

  @override
  String noticeShieldUsedBody(int streak) {
    return 'Your $streak-day streak is still going.';
  }

  @override
  String noticeShieldEarnedBody(int days) {
    return 'That was $days complete days in one month. It is ready if you need it.';
  }

  @override
  String widgetDone(int done, int total) {
    return '$done of $total done';
  }

  @override
  String widgetStage(String stage, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leaves',
      one: '1 leaf',
    );
    return '$stage, $_temp0';
  }

  @override
  String get iconWater => 'Water';

  @override
  String get iconShoe => 'Shoe';

  @override
  String get iconBook => 'Book';

  @override
  String get iconSitting => 'Person sitting';

  @override
  String get iconCup => 'Cup';

  @override
  String get iconDumbbell => 'Dumbbell';

  @override
  String get noBackupFound =>
      'There is no Habitree backup in that account yet. You can start fresh.';

  @override
  String get mergeWaiting => 'Your phone and your backup have different trees.';
}
