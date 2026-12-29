import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../data/settings.dart';
import '../../domain/day.dart';
import '../../services/sounds.dart';
import '../account.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/habit_fields.dart';
import '../widgets/icons.dart';
import 'growth.dart';
import 'import.dart';

/// Google Play asks for this link inside the app. The page is in website/public.
final _policy = Uri.parse('https://habitree-519216.web.app/privacy.html');

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  bool? _allowed;
  bool? _onTime;
  Quiet? _quiet;
  bool _signingIn = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_allowed == null) _checkAllowed();
  }

  /// The permission can change in Android's own settings while the app is away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkAllowed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkAllowed() async {
    final scope = HabitreeScope.of(context);
    final reminders = scope.reminders;
    final allowed = await reminders.allowed();
    final onTime = await reminders.onTime();
    final quiet = await scope.sounds.quiet();
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _onTime = onTime;
      _quiet = quiet;
    });
  }

  Future<void> _addWidget() async {
    final asked = await HabitreeScope.of(context).addWidget();
    if (!asked && mounted) showNote(context, context.l.addWidgetByHand);
  }

  Future<void> _openPolicy() async {
    var opened = false;
    try {
      opened = await HabitreeScope.of(context).openPage(_policy);
    } catch (e) {
      debugPrint('Could not open the page: $e');
    }
    if (!opened && mounted) {
      showNote(context, context.l.pageNotOpened('${_policy.host}${_policy.path}'));
    }
  }

  Future<void> _allowOnTime() async {
    await HabitreeScope.of(context).reminders.askOnTime();
    await _checkAllowed();
  }

  Future<void> _turnOn() async {
    await HabitreeScope.of(context).reminders.askPermission();
    await _checkAllowed();
  }

  Future<bool> _set(Settings Function(Settings) change) =>
      saved(context, context.app.updateSettings(change));

  Future<void> _export() async {
    final app = context.app;
    final d = app.today;
    final date = '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.dayOfMonth}'.padLeft(2, '0')}';
    final name = 'habitree-$date.json';
    final files = HabitreeScope.of(context).files;
    final toPhone = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        backgroundColor: context.hb.surface,
        title: Text(context.l.exportData, style: display(22)),
        children: [
          for (final (words, value) in [
            (context.l.exportToPhone, true),
            (context.l.exportShare, false),
          ])
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              onPressed: () => Navigator.pop(context, value),
              child: Text(words, style: text(17)),
            ),
        ],
      ),
    );
    if (toPhone == null || !mounted) return;
    if (!toPhone) {
      await saved(context, files.share(name, app.exportText()));
      return;
    }
    var done = false;
    final ok = await saved(context, () async {
      done = await files.save(name, app.exportText());
    }());
    if (ok && done && mounted) showNote(context, context.l.exported);
  }

  Future<void> _pickTheme() async {
    final app = context.app;
    final l = context.l;
    final chosen = await showDialog<AppTheme>(
      context: context,
      builder: (context) => SimpleDialog(
        backgroundColor: context.hb.surface,
        title: Text(l.theme, style: display(22)),
        children: [
          for (final t in AppTheme.values)
            Semantics(
              checked: t == app.settings.theme,
              inMutuallyExclusiveGroup: true,
              child: SimpleDialogOption(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                onPressed: () => Navigator.pop(context, t),
                child: Row(
                  children: [
                    Expanded(child: Text(_themeName(context, t), style: text(17))),
                    if (t == app.settings.theme) HbIcon('check', color: context.hb.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (chosen != null && mounted) _set((s) => s.copyWith(theme: chosen));
  }

  static String _themeName(BuildContext context, AppTheme t) => switch (t) {
    AppTheme.system => context.l.themeSystem,
    AppTheme.light => context.l.themeLight,
    AppTheme.dark => context.l.themeDark,
  };

  Future<void> _signIn() async {
    setState(() => _signingIn = true);
    await signInWithGoogle(context);
    if (mounted) setState(() => _signingIn = false);
  }

  Future<void> _deleteBackup() async {
    final app = context.app;
    final l = context.l;
    final sure = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteBackupDialog(app.settings.account ?? ''),
    );
    if (sure != true || !mounted) return;
    setState(() => _deleting = true);
    var result = DeleteBackupResult.failed;
    final ok = await saved(context, () async {
      result = await app.deleteBackup();
    }());
    if (!mounted) return;
    setState(() => _deleting = false);
    if (!ok) return;
    switch (result) {
      case DeleteBackupResult.done:
        showNote(context, l.deleteBackupDone);
      case DeleteBackupResult.cancelled:
        break;
      case DeleteBackupResult.failed:
        showNote(context, l.deleteBackupFailed);
      case DeleteBackupResult.userLeft:
        // A dialog, because a note goes away too soon for something that needs doing.
        await showDialog<void>(context: context, builder: (_) => const _UserLeftDialog());
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    final l = context.l;
    return SafeArea(
      bottom: false,
      child: FillScroll(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        children: [
          TabTitle(l.tabSettings),
          const SizedBox(height: 10),
          _account(context, app),
          _Heading(l.language),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (name, language) in [
                ('English', AppLanguage.en),
                ('हिन्दी', AppLanguage.hi),
                (l.deviceLanguage, AppLanguage.system),
              ])
                ChoiceButton(
                  name,
                  size: 16,
                  on: s.language == language,
                  onTap: () => _set((s) => s.copyWith(language: language)),
                ),
            ],
          ),
          _Heading(l.reminders),
          if (_allowed == false)
            _Offer(l.remindersBlocked, action: l.turnOn, onTap: _turnOn)
          else if (_allowed == true && _onTime == false)
            _Offer(l.remindersLate, action: l.allowOnTime, onTap: _allowOnTime),
          _SwitchRow(
            l.eveningReminder,
            l.eveningReminderBody(context.clock(s.eveningMinutes)),
            value: s.eveningReminder,
            onChanged: (v) => _set((s) => s.copyWith(eveningReminder: v)),
            onTapText: () async {
              final minutes = await pickTime(context, s.eveningMinutes);
              if (minutes != null && context.mounted) {
                _set((s) => s.copyWith(eveningReminder: true, eveningMinutes: minutes));
              }
            },
          ),
          _SwitchRow(
            l.afterMissed,
            l.afterMissedBody,
            value: s.morningAfter,
            onChanged: (v) => _set((s) => s.copyWith(morningAfter: v)),
          ),
          _Heading(l.privacy),
          _SwitchRow(
            l.namesInNotifications,
            s.namesInNotifications ? l.namesInNotificationsOn : l.namesInNotificationsOff,
            value: s.namesInNotifications,
            onChanged: (v) => _set((s) => s.copyWith(namesInNotifications: v)),
          ),
          _SwitchRow(
            l.namesOnWidget,
            s.namesOnWidget ? l.namesOnWidgetOn : l.namesOnWidgetOff,
            value: s.namesOnWidget,
            onChanged: (v) => _set((s) => s.copyWith(namesOnWidget: v)),
          ),
          _LinkRow(l.addWidget, onTap: _addWidget),
          _LinkRow(l.privacyPolicy, onTap: _openPolicy),
          _Heading(l.treePage),
          _SwitchRow(
            l.movingScene,
            l.movingSceneBody,
            value: s.movement,
            onChanged: (v) => _set((s) => s.copyWith(movement: v)),
          ),
          _SwitchRow(
            l.sounds,
            _quiet == null ? l.soundsBody : context.quietWords(_quiet!),
            value: s.sounds,
            onChanged: (v) => _set((s) => s.copyWith(sounds: v)),
          ),
          if (s.sounds)
            _VolumeRow(
              s.soundVolume,
              onChanged: (v) async {
                final sounds = HabitreeScope.of(context).sounds;
                if (!await _set((s) => s.copyWith(soundVolume: v))) return;
                sounds.tick(3);
              },
            ),
          _Heading(l.yourTreeAndData),
          _LinkRow(l.howGrowthWorks, onTap: () => open(context, const GrowthScreen())),
          _LinkRow(l.theme, value: _themeName(context, s.theme), onTap: _pickTheme),
          _LinkRow(l.exportData, onTap: _export),
          _LinkRow(l.importData, onTap: () => open(context, const ImportScreen())),
        ],
      ),
    );
  }

  Widget _account(BuildContext context, AppController app) {
    final c = context.hb;
    final l = context.l;
    final s = app.settings;
    final signedIn = s.account != null;
    final ended = app.syncState == SyncState.ended;
    final changing = _signingIn || _deleting;
    final synced = s.lastSynced == null ? null : DateTime.fromMillisecondsSinceEpoch(s.lastSynced!);
    final body = switch (app.syncState) {
      SyncState.off => l.notBackedUpBody,
      SyncState.syncing => l.syncing,
      SyncState.failed => l.syncFailed,
      SyncState.ended => l.accessEnded,
      SyncState.idle when synced == null => s.account!,
      SyncState.idle => l.lastSynced(
        s.account!,
        '${context.shortDay(Day.of(synced!))}, ${context.clock(synced.hour * 60 + synced.minute)}',
      ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: c.surfaceSoft, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HbIcon(signedIn ? 'cloud' : 'phone', size: 28, stroke: 1.8, color: c.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ended
                            ? l.backupStopped
                            : signedIn
                            ? l.backedUp
                            : l.notBackedUp,
                        style: text(17, weight: 700, height: 1.38),
                      ),
                      Text(body, style: text(16, height: 1.38, color: c.inkMuted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!signedIn || ended)
            HbButton(
              signedIn ? l.signInAgain : l.continueWithGoogle,
              kind: ButtonKind.line,
              busy: _signingIn,
              onPressed: _deleting ? null : _signIn,
            )
          else
            HbButton(
              l.syncNow,
              kind: ButtonKind.line,
              busy: app.syncState == SyncState.syncing,
              onPressed: changing ? null : app.sync,
            ),
          if (signedIn) ...[
            HbButton(
              l.signOut,
              kind: ButtonKind.quiet,
              onPressed: changing
                  ? null
                  : () async {
                      final ok = await saved(context, app.signOut());
                      if (ok && context.mounted) showNote(context, l.signedOut);
                    },
            ),
            HbButton(
              l.deleteBackup,
              kind: ButtonKind.quiet,
              busy: _deleting,
              onPressed: changing ? null : _deleteBackup,
            ),
          ],
        ],
      ),
    );
  }
}

class _DeleteBackupDialog extends StatelessWidget {
  const _DeleteBackupDialog(this.email);
  final String email;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      backgroundColor: context.hb.surface,
      scrollable: true,
      title: Text(l.deleteBackupTitle, style: display(22)),
      content: Text(l.deleteBackupBody(email), style: text(16)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.delete),
        ),
      ],
    );
  }
}

class _UserLeftDialog extends StatelessWidget {
  const _UserLeftDialog();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      backgroundColor: context.hb.surface,
      scrollable: true,
      title: Text(l.userLeftTitle, style: display(22)),
      content: Text(l.userLeftBody, style: text(16)),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.ok))],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: SectionTitle(title, color: context.hb.primary),
  );
}

/// Something that is off on this phone, with a button that helps.
class _Offer extends StatelessWidget {
  const _Offer(this.message, {required this.action, required this.onTap});
  final String message;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: context.hb.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(child: Text(message)),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onTap,
            child: Text(action),
          ),
        ],
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 60),
    padding: const EdgeInsets.symmetric(vertical: 5),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.hb.line)),
    ),
    child: child,
  );
}

/// A slider that is saved, and heard, when it is let go.
class _VolumeRow extends StatefulWidget {
  const _VolumeRow(this.value, {required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;

  @override
  State<_VolumeRow> createState() => _VolumeRowState();
}

class _VolumeRowState extends State<_VolumeRow> {
  double? _dragged;

  @override
  Widget build(BuildContext context) => _Line(
    child: Row(
      children: [
        ExcludeSemantics(
          child: Text(context.l.soundVolume, style: text(17, weight: 500, height: 1.32)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              label: context.l.soundVolume,
              child: Slider(
                min: .1,
                divisions: 9,
                value: (_dragged ?? widget.value).clamp(.1, 1),
                onChanged: (v) => setState(() => _dragged = v),
                onChangeEnd: widget.onChanged,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow(
    this.title,
    this.body, {
    required this.value,
    required this.onChanged,
    this.onTapText,
  });
  final String title;
  final String body;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// What tapping the words does. Without it, they flip the switch.
  final VoidCallback? onTapText;

  @override
  Widget build(BuildContext context) {
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text(17, weight: 500, height: 1.32)),
        Text(body, style: text(15, height: 1.32, color: context.hb.inkMuted)),
      ],
    );
    final toggle = Switch(value: value, onChanged: onChanged);
    if (onTapText != null) {
      return _Line(
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: onTapText,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 50),
                    alignment: AlignmentDirectional.centerStart,
                    child: words,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Semantics(label: title, child: toggle),
          ],
        ),
      );
    }
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: _Line(
          child: Row(
            children: [
              Expanded(child: words),
              const SizedBox(width: 12),
              toggle,
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow(this.title, {required this.onTap, this.value});
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: _Line(
          child: Row(
            children: [
              Expanded(child: Text(title, style: text(17, weight: 500, height: 1.32))),
              if (value != null)
                Expanded(
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    style: text(16, color: context.hb.inkMuted),
                  ),
                ),
              const SizedBox(width: 8),
              HbIcon('forward', size: 20, color: context.hb.inkMuted),
            ],
          ),
        ),
      ),
    ),
  );
}
