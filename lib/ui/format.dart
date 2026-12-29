import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/day.dart';
import '../domain/ledger.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import '../l10n/app_localizations.dart';
import '../services/sounds.dart';

extension FormatContext on BuildContext {
  L10n get l => L10n.of(this);
  String get _tag => Localizations.localeOf(this).toLanguageTag();

  /// Monday, 28 December
  String longDay(Day d) => DateFormat('EEEE, d MMMM', _tag).format(d.asLocalDate);

  /// 28 December
  String dayAndMonth(Day d) => DateFormat('d MMMM', _tag).format(d.asLocalDate);

  /// 28 Dec
  String shortDay(Day d) => DateFormat('d MMM', _tag).format(d.asLocalDate);

  /// 28 December 2026
  String fullDay(Day d) => DateFormat('d MMMM y', _tag).format(d.asLocalDate);

  /// December 2026
  String monthYear(Day d) => DateFormat('MMMM y', _tag).format(d.asLocalDate);
  String monthName(Day d) => DateFormat('LLLL', _tag).format(d.asLocalDate);
  String monthShort(Day d) => DateFormat('LLL', _tag).format(d.asLocalDate);

  /// Weekday names, with Monday as 0. 1970-01-05 was a Monday.
  String weekdayLong(int i) => DateFormat('EEEE', _tag).format(Day(4 + i).asLocalDate);
  String weekdayShort(int i) => DateFormat('EEE', _tag).format(Day(4 + i).asLocalDate);
  String weekdayLetter(int i) => DateFormat('EEEEE', _tag).format(Day(4 + i).asLocalDate);

  String quietWords(Quiet quiet) => switch (quiet) {
    Quiet.silent => l.quietSilent,
    Quiet.doNotDisturb => l.quietDoNotDisturb,
    Quiet.volume => l.quietVolume,
  };

  /// Follows the phone's 12 or 24 hour setting.
  String clock(int minutes) => MaterialLocalizations.of(this).formatTimeOfDay(
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
  );

  String stageName(Stage s) => stageText(l, s);

  /// Every day, every day but one, or the days by name.
  String daysText(int weekdays) {
    final on = [
      for (var i = 0; i < 7; i++)
        if (weekdays & (1 << i) != 0) i,
    ];
    if (on.length == 7) return l.everyDay;
    if (on.length == 6) {
      return l.everyDayBut(
        weekdayLong([for (var i = 0; i < 7; i++) i].firstWhere((i) => !on.contains(i))),
      );
    }
    return on.map(weekdayShort).join(', ');
  }

  String statusName(DayStatus s) => switch (s) {
    DayStatus.complete => l.statusComplete,
    DayStatus.partial => l.statusPartial,
    DayStatus.missed => l.statusMissed,
    DayStatus.shielded => l.statusShielded,
    DayStatus.rest => l.statusRest,
    DayStatus.open => l.dayOpen,
  };
}

String stageText(L10n l, Stage s) => switch (s) {
  Stage.seed => l.stageSeed,
  Stage.sprout => l.stageSprout,
  Stage.seedling => l.stageSeedling,
  Stage.sapling => l.stageSapling,
  Stage.youngTree => l.stageYoungTree,
  Stage.matureTree => l.stageMatureTree,
};

int countDays(int weekdays) {
  var n = 0;
  for (var i = 0; i < 7; i++) {
    if (weekdays & (1 << i) != 0) n++;
  }
  return n;
}

/// The newest date with anything ticked.
Day? lastUsed(Snapshot s) {
  Day? last;
  for (final c in s.completions) {
    if (c.done && (last == null || c.day > last)) last = c.day;
  }
  return last;
}
