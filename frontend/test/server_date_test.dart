import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/core/utils/server_date.dart';

void main() {
  test('midnight IST sent as UTC is the India calendar day', () {
    expect(parseServerCalendarDate('2026-10-21T18:30:00.000Z'),
        DateTime(2026, 10, 22));
  });

  test('a plain date stays that date', () {
    expect(parseServerCalendarDate('2026-10-22'), DateTime(2026, 10, 22));
  });

  test('garbage is null', () {
    expect(parseServerCalendarDate('soon'), isNull);
  });

  test('a personal entry: its day, at the time it was logged', () {
    final created = DateTime(2026, 11, 27, 13, 43).toUtc().toIso8601String();
    // Old servers: midnight IST as UTC. New servers: a plain date.
    for (final day in ['2026-11-26T18:30:00.000Z', '2026-11-27']) {
      final d = personalExpenseDateTime(day, created);
      expect([d.year, d.month, d.day, d.hour, d.minute], [2026, 11, 27, 13, 43],
          reason: day);
    }
    // Backdated: yesterday's day, today's logging time.
    final back = personalExpenseDateTime('2026-11-25', created);
    expect([back.day, back.hour], [25, 13]);
    expect(personalExpenseDateTime(null, null), isA<DateTime>());
  });
}
