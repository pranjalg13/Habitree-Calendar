import '../domain/notification_plan.dart';

enum AppLanguage { system, en, hi }

enum AppTheme { system, light, dark }

/// Choices that belong to this device. They are not synced or exported.
class Settings {
  const Settings({
    this.language = AppLanguage.system,
    this.theme = AppTheme.system,
    this.eveningReminder = true,
    this.eveningMinutes = 20 * 60 + 30,
    this.morningAfter = true,
    this.namesInNotifications = false,
    this.namesOnWidget = false,
    this.movement = true,
    this.sounds = true,
    this.soundVolume = .5,
    this.onboarded = false,
    this.lastOpened,
    this.account,
    this.lastAccount,
    this.lastSynced,
  });

  final AppLanguage language;
  final AppTheme theme;
  final bool eveningReminder;
  final int eveningMinutes;
  final bool morningAfter;
  final bool namesInNotifications;
  final bool namesOnWidget;

  /// Whether the tree page moves, and answers with sounds.
  final bool movement;
  final bool sounds;

  /// From 0 to 1, on top of the phone's own media volume.
  final double soundVolume;
  final bool onboarded;

  /// Day number of the last visit, used to greet someone after a missed day.
  final int? lastOpened;

  /// Email of the signed-in Google account, or null.
  final String? account;

  /// Email of the last account this phone synced with. Kept after signing out, so that
  /// the habits do not move to someone else's account without a question.
  final String? lastAccount;

  /// Milliseconds since the epoch.
  final int? lastSynced;

  NoticeSettings get notices => NoticeSettings(
    evening: eveningReminder,
    eveningMinutes: eveningMinutes,
    morningAfter: morningAfter,
  );

  Settings copyWith({
    AppLanguage? language,
    AppTheme? theme,
    bool? eveningReminder,
    int? eveningMinutes,
    bool? morningAfter,
    bool? namesInNotifications,
    bool? namesOnWidget,
    bool? movement,
    bool? sounds,
    double? soundVolume,
    bool? onboarded,
    int? lastOpened,
    String? Function()? account,
    String? lastAccount,
    int? Function()? lastSynced,
  }) => Settings(
    language: language ?? this.language,
    theme: theme ?? this.theme,
    eveningReminder: eveningReminder ?? this.eveningReminder,
    eveningMinutes: eveningMinutes ?? this.eveningMinutes,
    morningAfter: morningAfter ?? this.morningAfter,
    namesInNotifications: namesInNotifications ?? this.namesInNotifications,
    namesOnWidget: namesOnWidget ?? this.namesOnWidget,
    movement: movement ?? this.movement,
    sounds: sounds ?? this.sounds,
    soundVolume: soundVolume ?? this.soundVolume,
    onboarded: onboarded ?? this.onboarded,
    lastOpened: lastOpened ?? this.lastOpened,
    account: account == null ? this.account : account(),
    lastAccount: lastAccount ?? this.lastAccount,
    lastSynced: lastSynced == null ? this.lastSynced : lastSynced(),
  );

  Map<String, String?> toMap() => {
    'language': language.name,
    'theme': theme.name,
    'eveningReminder': '$eveningReminder',
    'eveningMinutes': '$eveningMinutes',
    'morningAfter': '$morningAfter',
    'namesInNotifications': '$namesInNotifications',
    'namesOnWidget': '$namesOnWidget',
    'movement': '$movement',
    'sounds': '$sounds',
    'soundVolume': '$soundVolume',
    'onboarded': '$onboarded',
    'lastOpened': lastOpened?.toString(),
    'account': account,
    'lastAccount': lastAccount,
    'lastSynced': lastSynced?.toString(),
  };

  /// Anything missing or unreadable falls back to its default.
  factory Settings.fromMap(Map<String, String> m) {
    const base = Settings();
    bool flag(String key, bool fallback) => bool.tryParse(m[key] ?? '') ?? fallback;
    return Settings(
      language: AppLanguage.values.asNameMap()[m['language']] ?? base.language,
      theme: AppTheme.values.asNameMap()[m['theme']] ?? base.theme,
      eveningReminder: flag('eveningReminder', base.eveningReminder),
      eveningMinutes: int.tryParse(m['eveningMinutes'] ?? '') ?? base.eveningMinutes,
      morningAfter: flag('morningAfter', base.morningAfter),
      namesInNotifications: flag('namesInNotifications', base.namesInNotifications),
      namesOnWidget: flag('namesOnWidget', base.namesOnWidget),
      movement: flag('movement', base.movement),
      sounds: flag('sounds', base.sounds),
      soundVolume: (double.tryParse(m['soundVolume'] ?? '') ?? base.soundVolume).clamp(0, 1),
      onboarded: flag('onboarded', base.onboarded),
      lastOpened: int.tryParse(m['lastOpened'] ?? ''),
      account: m['account'],
      // Settings saved by older versions only have the account.
      lastAccount: m['lastAccount'] ?? m['account'],
      lastSynced: int.tryParse(m['lastSynced'] ?? ''),
    );
  }
}
