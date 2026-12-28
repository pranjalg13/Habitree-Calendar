/// A calendar date with no time and no time zone, stored as days since 1970-01-01.
///
/// Every rule in Habitree works on local calendar dates. Using a plain day number
/// keeps daylight saving changes and time zone travel out of the arithmetic.
extension type const Day(int number) implements int {
  factory Day.ymd(int year, int month, int day) =>
      Day(DateTime.utc(year, month, day).millisecondsSinceEpoch ~/ _msPerDay);

  /// The local calendar date that [time] falls on, in [time]'s own zone.
  factory Day.of(DateTime time) => Day.ymd(time.year, time.month, time.day);

  static const int _msPerDay = 86400000;

  DateTime get _utc => DateTime.utc(1970, 1, 1 + number);

  int get year => _utc.year;
  int get month => _utc.month;
  int get dayOfMonth => _utc.day;

  /// Monday is 0 and Sunday is 6.
  int get weekday => _utc.weekday - 1;

  Day get next => Day(number + 1);
  Day get previous => Day(number - 1);
  Day plus(int days) => Day(number + days);

  Day get firstOfMonth => Day.ymd(year, month, 1);
  Day get firstOfNextMonth => Day.ymd(year, month + 1, 1);
  bool get isLastOfMonth => next.dayOfMonth == 1;

  /// Year and month as one number, such as 202612.
  int get monthKey => year * 100 + month;

  /// Midnight at the start of this date in the device's zone. For formatting only.
  DateTime get asLocalDate => DateTime(year, month, dayOfMonth);
}
