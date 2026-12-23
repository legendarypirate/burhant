import 'package:burhant/theme/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatters', () {
    test('shifts UTC instants to Ulaanbaatar time', () {
      final instant = DateTime.utc(2026, 3, 4, 1, 30);
      expect(formatTime(instant), '09:30');
    });

    test('builds the UTC instant an Ulaanbaatar wall clock refers to', () {
      expect(
        instantFromUb('2026-03-04', 9, 30),
        DateTime.utc(2026, 3, 4, 1, 30),
      );
    });

    test('renders worked minutes in hours and minutes', () {
      expect(formatMinutes(45), '45м');
      expect(formatMinutes(120), '2ц');
      expect(formatMinutes(135), '2ц 15м');
      expect(formatMinutes(null), '—');
    });

    test('shifts months across year boundaries', () {
      expect(shiftMonth('2026-01', -1), '2025-12');
      expect(shiftMonth('2026-12', 1), '2027-01');
    });

    test('labels weekdays from a work date', () {
      expect(weekdayOf('2026-03-04'), 'Лх');
    });

    test('writes the long header date in Ulaanbaatar time', () {
      // 06:51 UTC = 14:51 in Ulaanbaatar, a Wednesday.
      expect(
        formatLongDateTime(DateTime.utc(2026, 12, 23, 6, 51)),
        '12-р сарын 23, Лхагва, 14:51',
      );
    });

    test('masks all but the last four account digits', () {
      expect(maskAccountNumber('5012345678'), '•••• 5678');
      expect(maskAccountNumber(''), '');
      expect(maskAccountNumber('123'), '123');
    });
  });
}
