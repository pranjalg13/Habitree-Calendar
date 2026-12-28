import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/domain/day.dart';

void main() {
  test('round trips every date over eight years, leap days included', () {
    var day = Day.ymd(2024, 1, 1);
    for (var t = DateTime.utc(2024); t.year < 2032; t = t.add(const Duration(days: 1))) {
      expect((day.year, day.month, day.dayOfMonth), (t.year, t.month, t.day));
      expect(day.weekday, t.weekday - 1);
      day = day.next;
    }
  });

  test('uses the local date of a time, whatever the hour', () {
    expect(Day.of(DateTime(2026, 12, 28)), Day.ymd(2026, 12, 28));
    expect(Day.of(DateTime(2026, 12, 28, 23, 59, 59, 999)), Day.ymd(2026, 12, 28));
    expect(Day.of(DateTime.utc(2026, 12, 28, 23, 59)), Day.ymd(2026, 12, 28));
  });

  test('daylight saving nights are still one day long', () {
    // Dates on which many zones have 23 or 25 hours.
    for (final (m, day) in [(3, 8), (3, 29), (10, 25), (11, 1)]) {
      expect(Day.of(DateTime(2026, m, day, 12)).next, Day.of(DateTime(2026, m, day + 1, 12)));
    }
  });

  test('month ends', () {
    expect(Day.ymd(2028, 2, 28).isLastOfMonth, isFalse);
    expect(Day.ymd(2028, 2, 29).isLastOfMonth, isTrue);
    expect(Day.ymd(2026, 2, 28).isLastOfMonth, isTrue);
    expect(Day.ymd(2026, 12, 31).firstOfNextMonth, Day.ymd(2027, 1, 1));
    expect(Day.ymd(2026, 12, 31).monthKey, 202612);
  });
}
