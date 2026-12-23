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
  });
}
