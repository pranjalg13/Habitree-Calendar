import 'day.dart';
import 'ledger.dart';
import 'models.dart';
import 'rules.dart';

/// What the home screen widget should show on one date.
class WidgetDay {
  const WidgetDay({
    required this.day,
    required this.points,
    required this.stage,
    required this.habits,
  });
  final Day day;
  final int points;
  final Stage stage;

  /// The habits scheduled that day, in list order, with whether each is done.
  final List<(Habit habit, bool done)> habits;

  int get done => habits.where((h) => h.$2).length;
}

/// How many dates are prepared. The widget reads the right one after midnight without
/// having to start the app.
const int widgetDays = 14;

/// Today and the days after it, assuming nothing else is ticked.
List<WidgetDay> planWidget(Snapshot data, Day today, {Rules rules = Rules.standard}) {
  final byId = {for (final h in data.habits) h.id: h};
  return [
    for (var day = today; day < today.plus(widgetDays); day = day.next)
      () {
        final ledger = Ledger.build(data, day, rules: rules);
        final record = ledger.todayRecord;
        return WidgetDay(
          day: day,
          points: ledger.points,
          stage: ledger.stage,
          habits: [
            for (final id in record.scheduled) (byId[id]!, record.done.contains(id)),
          ],
        );
      }(),
  ];
}
