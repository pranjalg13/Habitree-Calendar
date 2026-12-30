import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../data/settings.dart';
import '../../domain/ledger.dart';
import '../../domain/models.dart';
import '../account.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/day_mark.dart';
import '../widgets/habit_fields.dart';
import '../widgets/icons.dart';
import '../widgets/tree.dart';
import 'habit_form.dart';
import 'import.dart';

/// Five short steps. Nothing is saved until the last one, so leaving early and coming
/// back starts again without a half-made habit.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.initialStep = 1, this.initialOnTime = false});
  final int initialStep;

  /// Starts on the question about exact times, which is part of step 4.
  final bool initialOnTime;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late var _step = widget.initialStep;
  final _name = TextEditingController();
  var _kind = HabitKind.build;
  var _icon = 'leaf';
  var _color = habitColors.last;
  var _days = ScheduleVersion.everyDay;
  var _minutes = 7 * 60;
  var _remind = true;
  late var _onTimeQuestion = widget.initialOnTime;
  var _tried = false;
  var _asking = false;
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _go(int step) => setState(() {
    _step = step;
    _onTimeQuestion = false;
  });

  void _back() => _go(_onTimeQuestion ? 4 : _step - 1);

  Future<void> _finish({bool google = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = context.app;
    final ok = await saved(context, () async {
      // If the second save fails and is tried again, the habit is not added twice.
      if (app.data.isEmpty) {
        await app.addHabit(
          HabitDraft(
            name: _name.text,
            kind: _kind,
            icon: _icon,
            color: _color,
            weekdays: _days,
            reminderMinutes: _remind ? _minutes : null,
          ),
        );
      }
      if (google && mounted) await signInWithGoogle(context);
      await app.updateSettings((s) => s.copyWith(onboarded: true));
    }());
    if (!ok && mounted) setState(() => _busy = false);
  }

  Future<void> _askReminders() async {
    if (_asking) return;
    _asking = true;
    final reminders = HabitreeScope.of(context).reminders;
    final allowed = await reminders.askPermission();
    // Older Android versions allow exact times without asking.
    final late = allowed && !await reminders.onTime();
    _asking = false;
    if (!mounted) return;
    _remind = true;
    if (late) {
      setState(() => _onTimeQuestion = true);
    } else {
      _go(5);
      if (!allowed) showNote(context, context.l.remindersBlocked);
    }
  }

  /// Goes on whatever the answer is. Settings offers it again if it was no.
  Future<void> _askOnTime() async {
    if (_asking) return;
    _asking = true;
    final reminders = HabitreeScope.of(context).reminders;
    await reminders.askOnTime();
    final onTime = await reminders.onTime();
    _asking = false;
    if (!mounted) return;
    _go(5);
    if (!onTime) showNote(context, context.l.onTimeLater);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == 1,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _back();
    },
    child: Scaffold(
      body: KeyedSubtree(
        key: ValueKey((_step, _onTimeQuestion)),
        child: switch (_step) {
          1 => _Welcome(onNext: () => _go(2)),
          2 => _rules(context),
          3 => _firstHabit(context),
          4 => _onTimeQuestion ? _onTime(context) : _reminders(context),
          _ => _keepSafe(context),
        },
      ),
    ),
  );

  Widget _rules(BuildContext context) {
    final l = context.l;
    final rules = context.app.rules;
    return _StepPage(
      step: 2,
      onBack: () => _go(1),
      title: l.rulesTitle,
      body: l.rulesBody,
      bottom: [HbButton(l.next, onPressed: () => _go(3))],
      children: [
        const SizedBox(height: 18),
        _RuleRow(l.introDoneTitle, l.introDoneBody, leaves: 9, newLeaf: true),
        const SizedBox(height: 14),
        _RuleRow(l.introMissTitle, l.introMissBody, leaves: 8, fallen: true),
        const SizedBox(height: 14),
        _RuleRow(l.introShieldTitle, l.introShieldBody(rules.shieldDays), leaves: 9, shield: true),
        const SizedBox(height: 14),
        _RuleRow(l.introRestTitle, l.introRestBody, leaves: 9),
      ],
    );
  }

  Widget _firstHabit(BuildContext context) {
    final l = context.l;
    final c = context.hb;
    final ideas = [
      (l.suggestWalk, 'walk', habitColors[0], HabitKind.build),
      (l.suggestRead, 'book', habitColors[4], HabitKind.build),
      (l.suggestMeditate, 'calm', habitColors[1], HabitKind.build),
      (l.suggestSugar, 'cup', habitColors[2], HabitKind.avoid),
    ];
    return _StepPage(
      step: 3,
      onBack: () => _go(2),
      title: l.firstHabitTitle,
      body: l.firstHabitBody,
      bottom: [
        HbButton(
          l.next,
          onPressed: () {
            setState(() => _tried = true);
            if (_name.text.trim().isNotEmpty && _days != 0) _go(4);
          },
        ),
      ],
      children: [
        const SizedBox(height: 18),
        KindPicker(value: _kind, onChanged: (v) => setState(() => _kind = v)),
        const SizedBox(height: 20),
        NameField(
          controller: _name,
          error: _tried && _name.text.trim().isEmpty ? l.nameNeeded : null,
          onChanged: (_) => setState(() {
            // Typing something of their own drops the look of the suggestion.
            _icon = 'leaf';
            _color = habitColors.last;
          }),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (name, icon, color, kind) in ideas)
              if (name != _name.text)
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: c.surfaceSoft,
                    foregroundColor: c.ink,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: const StadiumBorder(),
                    textStyle: text(16, weight: 500),
                  ),
                  onPressed: () => setState(() {
                    _name.text = name;
                    _icon = icon;
                    _color = color;
                    _kind = kind;
                  }),
                  child: Text(name),
                ),
          ],
        ),
        const SizedBox(height: 20),
        DaysPicker(value: _days, error: _tried, onChanged: (v) => setState(() => _days = v)),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: FieldLabel(l.remindMeAt)),
            TimeButton(
              minutes: _minutes,
              large: true,
              onChanged: (v) => setState(() => _minutes = v),
            ),
          ],
        ),
      ],
    );
  }

  Widget _reminders(BuildContext context) {
    final l = context.l;
    return _StepPage(
      step: 4,
      onBack: () => _go(3),
      title: l.remindersTitle(context.clock(_minutes)),
      body: l.remindersBody,
      bottom: [
        HbButton(l.allowReminders, onPressed: _askReminders),
        const SizedBox(height: 2),
        HbButton(
          l.notNow,
          kind: ButtonKind.quiet,
          onPressed: () => setState(() {
            _remind = false;
            _step = 5;
          }),
        ),
      ],
      children: [
        const SizedBox(height: 20),
        _noticeScene(context),
        const SizedBox(height: 18),
        Text(l.remindersPrivacy, style: text(16, height: 1.42)),
      ],
    );
  }

  Widget _onTime(BuildContext context) {
    final l = context.l;
    return _StepPage(
      step: 4,
      onBack: _back,
      title: l.onTimeTitle(context.clock(_minutes)),
      body: l.onTimeBody,
      bottom: [
        HbButton(l.onTimeAllow, onPressed: _askOnTime),
        const SizedBox(height: 2),
        HbButton(l.notNow, kind: ButtonKind.quiet, onPressed: () => _go(5)),
      ],
      children: [
        const SizedBox(height: 20),
        _noticeScene(context),
        const SizedBox(height: 18),
        Text(l.onTimeHow, style: text(16, height: 1.42)),
      ],
    );
  }

  Widget _noticeScene(BuildContext context) {
    final l = context.l;
    return _Wide(
      child: Scene(
        height: 330,
        hill: 110,
        sun: const Offset(330, 150),
        sunRadius: 24,
        child: Stack(
          children: [
            const Positioned(left: 70, top: 62, child: StillTree(leaves: 0, size: 250)),
            Positioned(
              left: 20,
              right: 20,
              top: 22,
              child: _NoticePreview(
                title: l.noticeHabitTitle,
                body: l.noticeHabitBody,
                time: context.clock(_minutes),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _keepSafe(BuildContext context) {
    final l = context.l;
    return _StepPage(
      step: 5,
      onBack: _busy ? null : () => _go(4),
      title: l.accountTitle,
      body: l.accountBody,
      bottom: [
        HbButton(l.keepOnPhone, busy: _busy, onPressed: _finish),
        const SizedBox(height: 2),
        HbButton(
          l.continueWithGoogle,
          kind: ButtonKind.quiet,
          onPressed: _busy ? null : () => _finish(google: true),
        ),
      ],
      children: [
        const SizedBox(height: 20),
        const _Wide(
          child: Scene(
            height: 250,
            hill: 90,
            sun: Offset(70, 60),
            sunRadius: 26,
            child: Stack(
              children: [Positioned(left: 70, top: -12, child: StillTree(leaves: 0, size: 250))],
            ),
          ),
        ),
        const SizedBox(height: 22),
        _Place('phone', l.onThisPhone, l.onThisPhoneBody),
        const SizedBox(height: 18),
        _Place('cloud', l.withGoogle, l.withGoogleBody),
      ],
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onNext});
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final app = context.app;
    final c = context.hb;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final screen = MediaQuery.sizeOf(context);
    final height = (screen.height * 500 / 844).clamp(280.0, 620.0);
    final tree = height * .752;
    return SafeArea(
      top: false,
      child: FillScroll(
        bottom: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              children: [
                HbButton(l.plantSeed, onPressed: onNext),
                HbButton(
                  l.restoreBackup,
                  kind: ButtonKind.quiet,
                  onPressed: () => open(context, const ImportScreen()),
                ),
              ],
            ),
          ),
        ],
        children: [
          Scene(
            height: height,
            hill: height * .3,
            sun: Offset(58, height * .172),
            sunRadius: 28,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: height * .196,
                  child: Center(
                    child: Transform.translate(
                      offset: const Offset(-9, 0),
                      child: StillTree(leaves: 365, size: tree),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: MediaQuery.paddingOf(context).top + 10,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: ShapeDecoration(color: c.surface, shape: const StadiumBorder()),
                    child: Row(
                      children: [
                        for (final (name, language, on) in [
                          ('English', AppLanguage.en, !hindi),
                          ('हिन्दी', AppLanguage.hi, hindi),
                        ])
                          Semantics(
                            checked: on,
                            inMutuallyExclusiveGroup: true,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 44),
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                backgroundColor: on ? c.primary : null,
                                foregroundColor: on ? c.onPrimary : c.ink,
                                shape: const StadiumBorder(),
                                textStyle: text(16, weight: 600),
                              ),
                              onPressed: () => saved(
                                context,
                                app.updateSettings((s) => s.copyWith(language: language)),
                              ),
                              child: Text(name),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l.welcomeTitle,
                    style: display(33, weight: 700, height: hindi ? 1.25 : 1.1),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l.welcomeBody(app.rules.matureAt),
                  style: text(17, height: 1.42, color: c.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  const _StepPage({
    required this.step,
    required this.onBack,
    required this.title,
    required this.body,
    required this.children,
    required this.bottom,
  });
  final int step;
  final VoidCallback? onBack;
  final String title;
  final String body;
  final List<Widget> children;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 22, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              HbIconButton('back', label: context.l.back, onPressed: onBack),
              Semantics(
                label: context.l.stepOf(step, 5),
                child: Row(children: [LeafPips(done: step, total: 5, size: 20)]),
              ),
            ],
          ),
        ),
        Expanded(
          child: FillScroll(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            bottom: bottom,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: display(30, weight: 700, height: 1.15)),
              ),
              const SizedBox(height: 6),
              Text(body, style: text(17, height: 1.42, color: context.hb.inkMuted)),
              ...children,
            ],
          ),
        ),
      ],
    ),
  );
}

/// Lets a picture run past the page's side padding to the screen edges.
class _Wide extends StatelessWidget {
  const _Wide({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth + 48;
      return SizedBox(
        height: (child as Scene).height,
        child: OverflowBox(maxWidth: width, minWidth: width, child: child),
      );
    },
  );
}

class _RuleRow extends StatelessWidget {
  const _RuleRow(
    this.title,
    this.body, {
    required this.leaves,
    this.newLeaf = false,
    this.fallen = false,
    this.shield = false,
  });
  final String title;
  final String body;
  final int leaves;
  final bool newLeaf;
  final bool fallen;
  final bool shield;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    return MergeSemantics(
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: 96,
              height: 96,
              color: c.sky,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 18,
                    child: ColoredBox(color: c.hill),
                  ),
                  Positioned(
                    left: -32,
                    top: -66,
                    child: StillTree(leaves: leaves, size: 160, newLeaf: newLeaf),
                  ),
                  if (fallen) const Positioned(right: 8, bottom: 5, child: FallenLeaf(size: 17)),
                  if (shield)
                    const Positioned(
                      right: 2,
                      bottom: 2,
                      child: DayMark(DayStatus.shielded, size: 32),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: display(19)),
                Text(body, style: text(16, height: 1.38, color: c.inkMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticePreview extends StatelessWidget {
  const _NoticePreview({required this.title, required this.body, required this.time});
  final String title;
  final String body;
  final String time;

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
              child: HbIcon('leaf', size: 20, color: c.onPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${context.l.appName}, $time',
                    style: text(14, height: 1.36, color: c.inkMuted),
                  ),
                  Text(title, style: text(16, weight: 700, height: 1.36)),
                  Text(body, style: text(16, height: 1.36)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place(this.icon, this.title, this.body);
  final String icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HbIcon(icon, size: 30, stroke: 1.8, color: context.hb.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: display(20, height: 1.25)),
              Text(body, style: text(16, color: context.hb.inkMuted)),
            ],
          ),
        ),
      ],
    ),
  );
}
