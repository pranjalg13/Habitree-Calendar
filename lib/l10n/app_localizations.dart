import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('hi')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Habitree'**
  String get appName;

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get tabCalendar;

  /// No description provided for @tabStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get tabStatistics;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @stageSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get stageSeed;

  /// No description provided for @stageSprout.
  ///
  /// In en, this message translates to:
  /// **'Sprout'**
  String get stageSprout;

  /// No description provided for @stageSeedling.
  ///
  /// In en, this message translates to:
  /// **'Seedling'**
  String get stageSeedling;

  /// No description provided for @stageSapling.
  ///
  /// In en, this message translates to:
  /// **'Sapling'**
  String get stageSapling;

  /// No description provided for @stageYoungTree.
  ///
  /// In en, this message translates to:
  /// **'Young tree'**
  String get stageYoungTree;

  /// No description provided for @stageMatureTree.
  ///
  /// In en, this message translates to:
  /// **'Mature tree'**
  String get stageMatureTree;

  /// No description provided for @addHabit.
  ///
  /// In en, this message translates to:
  /// **'Add a habit'**
  String get addHabit;

  /// No description provided for @seeAllHabits.
  ///
  /// In en, this message translates to:
  /// **'See all habits'**
  String get seeAllHabits;

  /// No description provided for @avoid.
  ///
  /// In en, this message translates to:
  /// **'Avoid'**
  String get avoid;

  /// No description provided for @statusComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get statusComplete;

  /// No description provided for @statusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly done'**
  String get statusPartial;

  /// No description provided for @statusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get statusMissed;

  /// No description provided for @statusShielded.
  ///
  /// In en, this message translates to:
  /// **'Shielded'**
  String get statusShielded;

  /// No description provided for @statusRest.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get statusRest;

  /// No description provided for @dayComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete. One leaf grew.'**
  String get dayComplete;

  /// No description provided for @dayCompleteMature.
  ///
  /// In en, this message translates to:
  /// **'Complete. Your tree is fully grown.'**
  String get dayCompleteMature;

  /// No description provided for @dayPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly done. One leaf fell.'**
  String get dayPartial;

  /// No description provided for @dayMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed. One leaf fell.'**
  String get dayMissed;

  /// No description provided for @dayMissedNoLeaf.
  ///
  /// In en, this message translates to:
  /// **'Not finished. There was no leaf to lose.'**
  String get dayMissedNoLeaf;

  /// No description provided for @dayShielded.
  ///
  /// In en, this message translates to:
  /// **'A shield protected this day.'**
  String get dayShielded;

  /// No description provided for @dayRest.
  ///
  /// In en, this message translates to:
  /// **'Rest day. Nothing scheduled.'**
  String get dayRest;

  /// No description provided for @dayOpen.
  ///
  /// In en, this message translates to:
  /// **'Today, still open.'**
  String get dayOpen;

  /// No description provided for @dayFuture.
  ///
  /// In en, this message translates to:
  /// **'Not here yet.'**
  String get dayFuture;

  /// No description provided for @dayBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Before you planted your seed.'**
  String get dayBeforeStart;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @notDone.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get notDone;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @daysInARow.
  ///
  /// In en, this message translates to:
  /// **'days in a row'**
  String get daysInARow;

  /// No description provided for @completionRate.
  ///
  /// In en, this message translates to:
  /// **'Completion rate'**
  String get completionRate;

  /// No description provided for @successfulDays.
  ///
  /// In en, this message translates to:
  /// **'Successful days'**
  String get successfulDays;

  /// No description provided for @leavesOnTree.
  ///
  /// In en, this message translates to:
  /// **'Leaves on your tree'**
  String get leavesOnTree;

  /// No description provided for @completeDaysByMonth.
  ///
  /// In en, this message translates to:
  /// **'Complete days each month'**
  String get completeDaysByMonth;

  /// No description provided for @shieldsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shields'**
  String get shieldsTitle;

  /// No description provided for @howTheyWork.
  ///
  /// In en, this message translates to:
  /// **'How they work'**
  String get howTheyWork;

  /// No description provided for @shieldUsed.
  ///
  /// In en, this message translates to:
  /// **'Protected your streak'**
  String get shieldUsed;

  /// No description provided for @shieldEarned.
  ///
  /// In en, this message translates to:
  /// **'Shield earned'**
  String get shieldEarned;

  /// No description provided for @growthTitle.
  ///
  /// In en, this message translates to:
  /// **'How your tree grows'**
  String get growthTitle;

  /// No description provided for @whatEachDayDoes.
  ///
  /// In en, this message translates to:
  /// **'What each day does'**
  String get whatEachDayDoes;

  /// No description provided for @ruleCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish every habit due today'**
  String get ruleCompleteTitle;

  /// No description provided for @ruleCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your tree gets one leaf.'**
  String get ruleCompleteBody;

  /// No description provided for @ruleMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'Miss some or all of them'**
  String get ruleMissedTitle;

  /// No description provided for @ruleMissedBody.
  ///
  /// In en, this message translates to:
  /// **'One leaf falls. You never go below zero.'**
  String get ruleMissedBody;

  /// No description provided for @ruleShieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Hold a shield when you miss'**
  String get ruleShieldTitle;

  /// No description provided for @ruleShieldBody.
  ///
  /// In en, this message translates to:
  /// **'It is used for you. No leaf falls and your streak stays.'**
  String get ruleShieldBody;

  /// No description provided for @ruleRestTitle.
  ///
  /// In en, this message translates to:
  /// **'Have nothing scheduled'**
  String get ruleRestTitle;

  /// No description provided for @ruleRestBody.
  ///
  /// In en, this message translates to:
  /// **'That is a rest day. Nothing changes.'**
  String get ruleRestBody;

  /// No description provided for @earningShields.
  ///
  /// In en, this message translates to:
  /// **'Earning shields.'**
  String get earningShields;

  /// No description provided for @startToday.
  ///
  /// In en, this message translates to:
  /// **'Start today'**
  String get startToday;

  /// No description provided for @goToToday.
  ///
  /// In en, this message translates to:
  /// **'Go to today'**
  String get goToToday;

  /// No description provided for @newHabit.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get newHabit;

  /// No description provided for @editHabit.
  ///
  /// In en, this message translates to:
  /// **'Edit habit'**
  String get editHabit;

  /// No description provided for @kindBuild.
  ///
  /// In en, this message translates to:
  /// **'Something to do'**
  String get kindBuild;

  /// No description provided for @kindAvoid.
  ///
  /// In en, this message translates to:
  /// **'Something to avoid'**
  String get kindAvoid;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'(optional)'**
  String get optional;

  /// No description provided for @nameHint.
  ///
  /// In en, this message translates to:
  /// **'Morning walk'**
  String get nameHint;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Anything that helps you remember'**
  String get noteHint;

  /// No description provided for @iconAndColor.
  ///
  /// In en, this message translates to:
  /// **'Icon and color'**
  String get iconAndColor;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @pickADay.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one day'**
  String get pickADay;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @onlyThisHabit.
  ///
  /// In en, this message translates to:
  /// **'Only for this habit'**
  String get onlyThisHabit;

  /// No description provided for @saveHabit.
  ///
  /// In en, this message translates to:
  /// **'Save habit'**
  String get saveHabit;

  /// No description provided for @nameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Give your habit a name'**
  String get nameNeeded;

  /// No description provided for @allHabits.
  ///
  /// In en, this message translates to:
  /// **'All habits'**
  String get allHabits;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @noHabits.
  ///
  /// In en, this message translates to:
  /// **'No habits yet'**
  String get noHabits;

  /// No description provided for @noHabitsBody.
  ///
  /// In en, this message translates to:
  /// **'Add one small thing to start growing your tree.'**
  String get noHabitsBody;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archiveBody.
  ///
  /// In en, this message translates to:
  /// **'Stops from today. Past days stay as they are.'**
  String get archiveBody;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'Asks first, then recounts your history.'**
  String get deleteBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Grow a tree, one good day at a time.'**
  String get welcomeTitle;

  /// No description provided for @plantSeed.
  ///
  /// In en, this message translates to:
  /// **'Plant my seed'**
  String get plantSeed;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get restoreBackup;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @rulesTitle.
  ///
  /// In en, this message translates to:
  /// **'One day, one leaf.'**
  String get rulesTitle;

  /// No description provided for @rulesBody.
  ///
  /// In en, this message translates to:
  /// **'That is the whole idea. Here is how each kind of day plays out.'**
  String get rulesBody;

  /// No description provided for @introDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything done'**
  String get introDoneTitle;

  /// No description provided for @introDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your tree gets a new leaf.'**
  String get introDoneBody;

  /// No description provided for @introMissTitle.
  ///
  /// In en, this message translates to:
  /// **'A missed day'**
  String get introMissTitle;

  /// No description provided for @introMissBody.
  ///
  /// In en, this message translates to:
  /// **'One leaf falls. The rest of your tree stays.'**
  String get introMissBody;

  /// No description provided for @introShieldTitle.
  ///
  /// In en, this message translates to:
  /// **'A shielded day'**
  String get introShieldTitle;

  /// No description provided for @introRestTitle.
  ///
  /// In en, this message translates to:
  /// **'A rest day'**
  String get introRestTitle;

  /// No description provided for @introRestBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled, so nothing changes.'**
  String get introRestBody;

  /// No description provided for @firstHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'What will you start with?'**
  String get firstHabitTitle;

  /// No description provided for @firstHabitBody.
  ///
  /// In en, this message translates to:
  /// **'One small thing is plenty. You can add more later.'**
  String get firstHabitBody;

  /// No description provided for @remindMeAt.
  ///
  /// In en, this message translates to:
  /// **'Remind me at'**
  String get remindMeAt;

  /// No description provided for @suggestWalk.
  ///
  /// In en, this message translates to:
  /// **'Morning walk'**
  String get suggestWalk;

  /// No description provided for @suggestRead.
  ///
  /// In en, this message translates to:
  /// **'Read 10 pages'**
  String get suggestRead;

  /// No description provided for @suggestMeditate.
  ///
  /// In en, this message translates to:
  /// **'Meditate'**
  String get suggestMeditate;

  /// No description provided for @suggestSugar.
  ///
  /// In en, this message translates to:
  /// **'No sugar in tea'**
  String get suggestSugar;

  /// No description provided for @remindersBody.
  ///
  /// In en, this message translates to:
  /// **'Android will ask for your permission next. This is what a reminder looks like:'**
  String get remindersBody;

  /// No description provided for @remindersPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Habit names stay off your lock screen unless you choose to show them in Settings.'**
  String get remindersPrivacy;

  /// No description provided for @allowReminders.
  ///
  /// In en, this message translates to:
  /// **'Allow reminders'**
  String get allowReminders;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @onTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Should reminders come right at {time}?'**
  String onTimeTitle(String time);

  /// No description provided for @onTimeBody.
  ///
  /// In en, this message translates to:
  /// **'To save battery, Android may hold them back for up to an hour unless you allow exact times.'**
  String get onTimeBody;

  /// No description provided for @onTimeHow.
  ///
  /// In en, this message translates to:
  /// **'Android opens a page with one switch. Turn it on, then come back here.'**
  String get onTimeHow;

  /// No description provided for @onTimeAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow exact times'**
  String get onTimeAllow;

  /// No description provided for @onTimeLater.
  ///
  /// In en, this message translates to:
  /// **'Reminders may come up to an hour late. You can change this in Settings.'**
  String get onTimeLater;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'You do not need an account.'**
  String get accountTitle;

  /// No description provided for @accountBody.
  ///
  /// In en, this message translates to:
  /// **'Habitree works fully on this phone, even offline.'**
  String get accountBody;

  /// No description provided for @onThisPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get onThisPhone;

  /// No description provided for @onThisPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'Private to you. If you lose the phone, you lose the tree, unless you export it.'**
  String get onThisPhoneBody;

  /// No description provided for @withGoogle.
  ///
  /// In en, this message translates to:
  /// **'Backed up with Google'**
  String get withGoogle;

  /// No description provided for @withGoogleBody.
  ///
  /// In en, this message translates to:
  /// **'Adds a cloud copy and syncs your other devices.'**
  String get withGoogleBody;

  /// No description provided for @keepOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Keep it on this phone'**
  String get keepOnPhone;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @notBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Not backed up'**
  String get notBackedUp;

  /// No description provided for @notBackedUpBody.
  ///
  /// In en, this message translates to:
  /// **'Everything is saved on this phone only.'**
  String get notBackedUpBody;

  /// No description provided for @backedUp.
  ///
  /// In en, this message translates to:
  /// **'Backed up with Google'**
  String get backedUp;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncing;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sync. Your progress is safe on this phone.'**
  String get syncFailed;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out. Your tree is still on this phone.'**
  String get signedOut;

  /// No description provided for @backupStopped.
  ///
  /// In en, this message translates to:
  /// **'Backup has stopped'**
  String get backupStopped;

  /// No description provided for @accessEnded.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in no longer works. Your progress is safe on this phone.'**
  String get accessEnded;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @deleteBackup.
  ///
  /// In en, this message translates to:
  /// **'Delete account and backup'**
  String get deleteBackup;

  /// No description provided for @deleteBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account and backup?'**
  String get deleteBackupTitle;

  /// No description provided for @deleteBackupDone.
  ///
  /// In en, this message translates to:
  /// **'Account and backup deleted. Your tree is still on this phone.'**
  String get deleteBackupDone;

  /// No description provided for @deleteBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Deleting did not finish. Your backup may still be online, and you are still signed in.'**
  String get deleteBackupFailed;

  /// No description provided for @userLeftTitle.
  ///
  /// In en, this message translates to:
  /// **'One step is left'**
  String get userLeftTitle;

  /// No description provided for @userLeftBody.
  ///
  /// In en, this message translates to:
  /// **'Your backup is deleted and you are signed out, but your name and email are still saved with Habitree. To remove them too, sign in again and delete once more.'**
  String get userLeftBody;

  /// No description provided for @copyHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy your habits to this account?'**
  String get copyHabitsTitle;

  /// No description provided for @copyHabits.
  ///
  /// In en, this message translates to:
  /// **'Copy habits'**
  String get copyHabits;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in did not finish. Nothing was changed.'**
  String get signInFailed;

  /// No description provided for @signInNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is not set up in this version of the app.'**
  String get signInNotSetUp;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @deviceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get deviceLanguage;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @eveningReminder.
  ///
  /// In en, this message translates to:
  /// **'Evening reminder'**
  String get eveningReminder;

  /// No description provided for @afterMissed.
  ///
  /// In en, this message translates to:
  /// **'After a missed or shielded day'**
  String get afterMissed;

  /// No description provided for @afterMissedBody.
  ///
  /// In en, this message translates to:
  /// **'A short note the next morning'**
  String get afterMissedBody;

  /// No description provided for @remindersBlocked.
  ///
  /// In en, this message translates to:
  /// **'Reminders are turned off for Habitree on this phone.'**
  String get remindersBlocked;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @remindersLate.
  ///
  /// In en, this message translates to:
  /// **'Android may deliver reminders up to an hour late.'**
  String get remindersLate;

  /// No description provided for @allowOnTime.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get allowOnTime;

  /// No description provided for @addWidget.
  ///
  /// In en, this message translates to:
  /// **'Add the widget to the home screen'**
  String get addWidget;

  /// No description provided for @addWidgetByHand.
  ///
  /// In en, this message translates to:
  /// **'Hold an empty spot on your home screen, then choose Widgets and Habitree.'**
  String get addWidgetByHand;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @pageNotOpened.
  ///
  /// In en, this message translates to:
  /// **'No browser could open the page. The address is {address}.'**
  String pageNotOpened(String address);

  /// No description provided for @namesInNotifications.
  ///
  /// In en, this message translates to:
  /// **'Show habit names in notifications'**
  String get namesInNotifications;

  /// No description provided for @namesInNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Off, so names stay off your lock screen'**
  String get namesInNotificationsOff;

  /// No description provided for @namesInNotificationsOn.
  ///
  /// In en, this message translates to:
  /// **'On, so names can appear on your lock screen'**
  String get namesInNotificationsOn;

  /// No description provided for @namesOnWidget.
  ///
  /// In en, this message translates to:
  /// **'Show habit names on the widget'**
  String get namesOnWidget;

  /// No description provided for @namesOnWidgetOff.
  ///
  /// In en, this message translates to:
  /// **'Off, so the widget shows counts only'**
  String get namesOnWidgetOff;

  /// No description provided for @namesOnWidgetOn.
  ///
  /// In en, this message translates to:
  /// **'On, so you can tick habits from the widget'**
  String get namesOnWidgetOn;

  /// No description provided for @treePage.
  ///
  /// In en, this message translates to:
  /// **'Tree page'**
  String get treePage;

  /// No description provided for @movingScene.
  ///
  /// In en, this message translates to:
  /// **'Moving scene'**
  String get movingScene;

  /// No description provided for @movingSceneBody.
  ///
  /// In en, this message translates to:
  /// **'The tree sways, with birds, or fireflies in the dark theme'**
  String get movingSceneBody;

  /// No description provided for @sounds.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get sounds;

  /// No description provided for @soundsBody.
  ///
  /// In en, this message translates to:
  /// **'When you tick a habit or tap the tree. Never on silent.'**
  String get soundsBody;

  /// No description provided for @quietSilent.
  ///
  /// In en, this message translates to:
  /// **'Your phone is on silent or vibrate, so the tree is quiet too.'**
  String get quietSilent;

  /// No description provided for @quietDoNotDisturb.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb is blocking all media on your phone, so the tree is quiet too.'**
  String get quietDoNotDisturb;

  /// No description provided for @quietVolume.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s media volume is all the way down.'**
  String get quietVolume;

  /// No description provided for @soundVolume.
  ///
  /// In en, this message translates to:
  /// **'Sound volume'**
  String get soundVolume;

  /// No description provided for @yourTreeAndData.
  ///
  /// In en, this message translates to:
  /// **'Your tree and data'**
  String get yourTreeAndData;

  /// No description provided for @howGrowthWorks.
  ///
  /// In en, this message translates to:
  /// **'How growth and shields work'**
  String get howGrowthWorks;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as device'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get exportData;

  /// No description provided for @exportToPhone.
  ///
  /// In en, this message translates to:
  /// **'Save to this phone'**
  String get exportToPhone;

  /// No description provided for @exportShare.
  ///
  /// In en, this message translates to:
  /// **'Send to another app'**
  String get exportShare;

  /// No description provided for @exported.
  ///
  /// In en, this message translates to:
  /// **'Saved. You can bring it back with \"Import from a file\".'**
  String get exported;

  /// No description provided for @importData.
  ///
  /// In en, this message translates to:
  /// **'Import from a file'**
  String get importData;

  /// No description provided for @importBadFile.
  ///
  /// In en, this message translates to:
  /// **'That file is not a Habitree backup, or it is damaged. Nothing was changed.'**
  String get importBadFile;

  /// No description provided for @importNewer.
  ///
  /// In en, this message translates to:
  /// **'That backup was made by a newer version of Habitree. Update the app, then try again.'**
  String get importNewer;

  /// No description provided for @imported.
  ///
  /// In en, this message translates to:
  /// **'Your backup is in place.'**
  String get imported;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get chooseFile;

  /// No description provided for @savedCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies saved on this phone'**
  String get savedCopies;

  /// No description provided for @savedCopiesNone.
  ///
  /// In en, this message translates to:
  /// **'Habitree saves a copy here before it replaces or combines anything.'**
  String get savedCopiesNone;

  /// No description provided for @mergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what to keep'**
  String get mergeTitle;

  /// No description provided for @mergeBodyCloud.
  ///
  /// In en, this message translates to:
  /// **'Your backup already has a tree in it. Nothing changes until you choose.'**
  String get mergeBodyCloud;

  /// No description provided for @mergeBodyFile.
  ///
  /// In en, this message translates to:
  /// **'This file has a tree in it, and so does your phone. Nothing changes until you choose.'**
  String get mergeBodyFile;

  /// No description provided for @thisPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get thisPhone;

  /// No description provided for @googleBackup.
  ///
  /// In en, this message translates to:
  /// **'Google backup'**
  String get googleBackup;

  /// No description provided for @backupFile.
  ///
  /// In en, this message translates to:
  /// **'Backup file'**
  String get backupFile;

  /// No description provided for @combineBoth.
  ///
  /// In en, this message translates to:
  /// **'Combine both'**
  String get combineBoth;

  /// No description provided for @useThisPhone.
  ///
  /// In en, this message translates to:
  /// **'Use this phone'**
  String get useThisPhone;

  /// No description provided for @useBackup.
  ///
  /// In en, this message translates to:
  /// **'Use the backup'**
  String get useBackup;

  /// No description provided for @mergeSafety.
  ///
  /// In en, this message translates to:
  /// **'We save a file of both trees first, so you can go back.'**
  String get mergeSafety;

  /// No description provided for @awayTitle.
  ///
  /// In en, this message translates to:
  /// **'Good to see you again.'**
  String get awayTitle;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not save. Please try again.'**
  String get saveFailed;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Habitree could not open your data. It has not been changed.'**
  String get loadFailed;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @noticeHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for a habit'**
  String get noticeHabitTitle;

  /// No description provided for @noticeHabitBody.
  ///
  /// In en, this message translates to:
  /// **'A small step for your tree.'**
  String get noticeHabitBody;

  /// No description provided for @noticeEveningBody.
  ///
  /// In en, this message translates to:
  /// **'There is still time before the day ends.'**
  String get noticeEveningBody;

  /// No description provided for @noticeShieldUsedTitle.
  ///
  /// In en, this message translates to:
  /// **'A shield covered yesterday'**
  String get noticeShieldUsedTitle;

  /// No description provided for @noticeShieldEarnedTitle.
  ///
  /// In en, this message translates to:
  /// **'You earned a shield'**
  String get noticeShieldEarnedTitle;

  /// No description provided for @noticeLeafTitle.
  ///
  /// In en, this message translates to:
  /// **'One leaf fell yesterday'**
  String get noticeLeafTitle;

  /// No description provided for @noticeMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'A new day for your tree'**
  String get noticeMissedTitle;

  /// No description provided for @channelReminders.
  ///
  /// In en, this message translates to:
  /// **'Habit reminders'**
  String get channelReminders;

  /// No description provided for @channelProgress.
  ///
  /// In en, this message translates to:
  /// **'Tree and shield news'**
  String get channelProgress;

  /// No description provided for @widgetSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all in Today'**
  String get widgetSeeAll;

  /// No description provided for @widgetRest.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get widgetRest;

  /// No description provided for @widgetOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Habitree to begin'**
  String get widgetOpen;

  /// No description provided for @restToday.
  ///
  /// In en, this message translates to:
  /// **'A rest day'**
  String get restToday;

  /// No description provided for @restTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled today. Your tree and streak stay as they are.'**
  String get restTodayBody;

  /// No description provided for @msgFresh.
  ///
  /// In en, this message translates to:
  /// **'A fresh day. Start with whichever is easiest.'**
  String get msgFresh;

  /// No description provided for @msgAlmost.
  ///
  /// In en, this message translates to:
  /// **'One more and today\'s leaf opens.'**
  String get msgAlmost;

  /// No description provided for @msgAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done. Today\'s leaf just opened.'**
  String get msgAllDone;

  /// No description provided for @msgAllDoneMature.
  ///
  /// In en, this message translates to:
  /// **'All done. Your tree is fully grown.'**
  String get msgAllDoneMature;

  /// No description provided for @optionsColorRust.
  ///
  /// In en, this message translates to:
  /// **'Rust'**
  String get optionsColorRust;

  /// No description provided for @optionsColorTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get optionsColorTeal;

  /// No description provided for @optionsColorRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get optionsColorRose;

  /// No description provided for @optionsColorOlive.
  ///
  /// In en, this message translates to:
  /// **'Olive'**
  String get optionsColorOlive;

  /// No description provided for @optionsColorViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get optionsColorViolet;

  /// No description provided for @optionsColorLeaf.
  ///
  /// In en, this message translates to:
  /// **'Leaf green'**
  String get optionsColorLeaf;

  /// No description provided for @leavesOf.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{leaf} other{leaves}}\nof {goal}'**
  String leavesOf(int count, int goal);

  /// No description provided for @dayStreak.
  ///
  /// In en, this message translates to:
  /// **'day streak'**
  String get dayStreak;

  /// No description provided for @shieldsOf.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{shield} other{shields}}\nof {max}'**
  String shieldsOf(int count, int max);

  /// No description provided for @habitsCompleted.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} habits completed'**
  String habitsCompleted(int done, int total);

  /// No description provided for @msgMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more and today\'s leaf opens.'**
  String msgMore(int count);

  /// No description provided for @treeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your tree: {stage}, {count, plural, =1{1 leaf} other{{count} leaves}}'**
  String treeLabel(String stage, int count);

  /// No description provided for @longestStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your longest streak is 1 day.} other{Your longest streak is {count} days.}}'**
  String longestStreak(int count);

  /// No description provided for @xOfY.
  ///
  /// In en, this message translates to:
  /// **'{x} of {y}'**
  String xOfY(int x, int y);

  /// No description provided for @reachLine.
  ///
  /// In en, this message translates to:
  /// **'Reach the dashed line, {days} days, to earn a shield.'**
  String reachLine(int days);

  /// No description provided for @shieldOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'{month}\'s shield is earned'**
  String shieldOnTheWay(String month);

  /// No description provided for @shieldProgress.
  ///
  /// In en, this message translates to:
  /// **'{count} of {days} days towards the next one'**
  String shieldProgress(int count, int days);

  /// No description provided for @arrives.
  ///
  /// In en, this message translates to:
  /// **'Arrives {date}'**
  String arrives(String date);

  /// No description provided for @monthBar.
  ///
  /// In en, this message translates to:
  /// **'{month}: {count, plural, =1{1 complete day} other{{count} complete days}}'**
  String monthBar(String month, int count);

  /// No description provided for @leavesRange.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String leavesRange(int from, int to);

  /// No description provided for @leavesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 leaf} other{{count} leaves}}'**
  String leavesCount(int count);

  /// No description provided for @youAreHere.
  ///
  /// In en, this message translates to:
  /// **'{count}, you are here'**
  String youAreHere(int count);

  /// No description provided for @earningShieldsBody.
  ///
  /// In en, this message translates to:
  /// **'Complete at least {days} scheduled days in a month and one shield arrives when the month ends. You can hold {max}.'**
  String earningShieldsBody(int days, int max);

  /// No description provided for @introShieldBody.
  ///
  /// In en, this message translates to:
  /// **'Complete {days} days in a month to earn a shield. It covers a miss for you.'**
  String introShieldBody(int days);

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Finish the day\'s habits and your tree gets a leaf. At {goal} leaves, it is fully grown.'**
  String welcomeBody(int goal);

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @daysAWeek.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day a week} other{{count} days a week}}'**
  String daysAWeek(int count);

  /// No description provided for @everyDayBut.
  ///
  /// In en, this message translates to:
  /// **'Every day but {day}'**
  String everyDayBut(String day);

  /// No description provided for @stoppedOn.
  ///
  /// In en, this message translates to:
  /// **'Stopped {date}'**
  String stoppedOn(String date);

  /// No description provided for @optionsFor.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String optionsFor(String name);

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteTitle(String name);

  /// No description provided for @deleteWarning.
  ///
  /// In en, this message translates to:
  /// **'It is removed from every past day too, so your leaves and streak will be recounted. To keep your history, archive it instead.'**
  String get deleteWarning;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'May we remind you at {time}?'**
  String remindersTitle(String time);

  /// No description provided for @remindersTitlePlain.
  ///
  /// In en, this message translates to:
  /// **'May we remind you?'**
  String get remindersTitlePlain;

  /// No description provided for @reminderAt.
  ///
  /// In en, this message translates to:
  /// **'Reminder time, {time}'**
  String reminderAt(String time);

  /// No description provided for @eveningReminderBody.
  ///
  /// In en, this message translates to:
  /// **'{time}, only if habits are left'**
  String eveningReminderBody(String time);

  /// No description provided for @copyHabitsBody.
  ///
  /// In en, this message translates to:
  /// **'This phone was last backed up to {from}. If you continue, its habits are copied to the backup of {to}.'**
  String copyHabitsBody(String from, String to);

  /// No description provided for @deleteBackupBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes the backup and the Habitree account of {email}. Google will ask you to choose the account once more. Your other phones stop syncing. The tree on this phone stays.'**
  String deleteBackupBody(String email);

  /// No description provided for @lastSynced.
  ///
  /// In en, this message translates to:
  /// **'{email}\nLast synced {when}'**
  String lastSynced(String email, String when);

  /// No description provided for @mergeSummary.
  ///
  /// In en, this message translates to:
  /// **'{leaves, plural, =1{1 leaf} other{{leaves} leaves}}, {habits, plural, =1{1 habit} other{{habits} habits}}'**
  String mergeSummary(int leaves, int habits);

  /// No description provided for @sinceDate.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String sinceDate(String date);

  /// No description provided for @lastRecordDate.
  ///
  /// In en, this message translates to:
  /// **'Last used {date}'**
  String lastRecordDate(String date);

  /// No description provided for @combineBothBody.
  ///
  /// In en, this message translates to:
  /// **'Keeps every habit and every day, then recounts your leaves from the full history. {count, plural, =1{You would have 1 leaf.} other{You would have {count} leaves.}}'**
  String combineBothBody(int count);

  /// No description provided for @useThisPhoneCloud.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Replaces the backup with your 1 leaf.} other{Replaces the backup with your {count} leaves.}}'**
  String useThisPhoneCloud(int count);

  /// No description provided for @useThisPhoneFile.
  ///
  /// In en, this message translates to:
  /// **'Leaves everything here as it is.'**
  String get useThisPhoneFile;

  /// No description provided for @useBackupBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Replaces this phone with the 1 leaf.} other{Replaces this phone with the {count} leaves.}}'**
  String useBackupBody(int count);

  /// No description provided for @missPartialTitle.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} still counts for something.'**
  String missPartialTitle(int done, int total);

  /// No description provided for @missTitle.
  ///
  /// In en, this message translates to:
  /// **'Today is a fresh start.'**
  String get missTitle;

  /// No description provided for @missPartialBody.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =0{Yesterday was partly done, so one leaf fell.} =1{Yesterday was partly done, so one leaf fell. The other one is right where you left it.} other{Yesterday was partly done, so one leaf fell. The other {left} are right where you left them.}}'**
  String missPartialBody(int left);

  /// No description provided for @missBody.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =0{Yesterday slipped by, so one leaf fell.} =1{Yesterday slipped by, so one leaf fell. The other one is right where you left it.} other{Yesterday slipped by, so one leaf fell. The other {left} are right where you left them.}}'**
  String missBody(int left);

  /// No description provided for @missNoLeafBody.
  ///
  /// In en, this message translates to:
  /// **'Yesterday was not finished, but there was no leaf to lose.'**
  String get missNoLeafBody;

  /// No description provided for @newStreak.
  ///
  /// In en, this message translates to:
  /// **'{best, plural, =0{A new streak can start today.} =1{A new streak can start today. Your longest, 1 day, stays on record.} other{A new streak can start today. Your longest, {best} days, stays on record.}}'**
  String newStreak(int best);

  /// No description provided for @shieldTitle.
  ///
  /// In en, this message translates to:
  /// **'A shield looked after yesterday.'**
  String get shieldTitle;

  /// No description provided for @shieldBody.
  ///
  /// In en, this message translates to:
  /// **'No leaf fell, and your {streak}-day streak is still going.'**
  String shieldBody(int streak);

  /// No description provided for @shieldLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{That was your last shield. Complete {days} days in a month to earn the next one.} =1{You have 1 shield left.} other{You have {count} shields left.}}'**
  String shieldLeft(int count, int days);

  /// No description provided for @awayBody.
  ///
  /// In en, this message translates to:
  /// **'{fell, plural, =0{No leaves fell while you were away.} =1{While you were away, 1 leaf fell.} other{While you were away, {fell} leaves fell.}} {left, plural, =0{Your seed is ready to grow again.} =1{1 is still on your tree.} other{{left} are still on your tree.}}'**
  String awayBody(int fell, int left);

  /// No description provided for @awayShields.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shield was used.} other{{count} shields were used.}}'**
  String awayShields(int count);

  /// No description provided for @noticeEveningTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One habit left today} =2{Two habits left today} other{{count} habits left today}}'**
  String noticeEveningTitle(int count);

  /// No description provided for @noticeLeafBody.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =0{Today is a fresh start.} =1{Your other leaf is fine. Today is a fresh start.} other{Your other {left} are fine. Today is a fresh start.}}'**
  String noticeLeafBody(int left);

  /// No description provided for @noticeShieldUsedBody.
  ///
  /// In en, this message translates to:
  /// **'Your {streak}-day streak is still going.'**
  String noticeShieldUsedBody(int streak);

  /// No description provided for @noticeShieldEarnedBody.
  ///
  /// In en, this message translates to:
  /// **'That was {days} complete days in one month. It is ready if you need it.'**
  String noticeShieldEarnedBody(int days);

  /// No description provided for @widgetDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String widgetDone(int done, int total);

  /// No description provided for @widgetStage.
  ///
  /// In en, this message translates to:
  /// **'{stage}, {count, plural, =1{1 leaf} other{{count} leaves}}'**
  String widgetStage(String stage, int count);

  /// No description provided for @iconWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get iconWater;

  /// No description provided for @iconShoe.
  ///
  /// In en, this message translates to:
  /// **'Shoe'**
  String get iconShoe;

  /// No description provided for @iconBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get iconBook;

  /// No description provided for @iconSitting.
  ///
  /// In en, this message translates to:
  /// **'Person sitting'**
  String get iconSitting;

  /// No description provided for @iconCup.
  ///
  /// In en, this message translates to:
  /// **'Cup'**
  String get iconCup;

  /// No description provided for @iconDumbbell.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell'**
  String get iconDumbbell;

  /// No description provided for @noBackupFound.
  ///
  /// In en, this message translates to:
  /// **'There is no Habitree backup in that account yet. You can start fresh.'**
  String get noBackupFound;

  /// No description provided for @mergeWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your phone and your backup have different trees.'**
  String get mergeWaiting;
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return L10nEn();
    case 'hi':
      return L10nHi();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
