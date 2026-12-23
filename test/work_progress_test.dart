import 'package:burhant/features/attendance/work_progress.dart';
import 'package:burhant/models/attendance.dart';
import 'package:burhant/theme/formatters.dart';
import 'package:burhant/widgets/work_ring.dart';
import 'package:flutter_test/flutter_test.dart';

Shift _shift(String start, String end) =>
    Shift.fromJson({'startTime': start, 'endTime': end});

AttendanceRecord _record({DateTime? checkIn, DateTime? checkOut}) =>
    AttendanceRecord(
      id: 1,
      workDate: '2026-12-23',
      checkInAt: checkIn,
      checkOutAt: checkOut,
      status: 'present',
      lateMinutes: 0,
      workedMinutes: null,
    );

/// Ulaanbaatar wall clock → UTC instant.
DateTime ub(String date, int hour, [int minute = 0]) =>
    instantFromUb(date, hour, minute);

void main() {
  const day = '2026-12-23';
  final office = _shift('09:00', '18:00');

  group('workProgress', () {
    test('is 0 before check-in, even mid-shift', () {
      expect(
        workProgress(
          workDate: day,
          shift: office,
          record: null,
          now: ub(day, 13),
        ),
        0,
      );
      expect(
        workProgress(
          workDate: day,
          shift: office,
          record: _record(),
          now: ub(day, 13),
        ),
        0,
      );
    });

    test('runs from shift start while working', () {
      final progress = workProgress(
        workDate: day,
        shift: office,
        record: _record(checkIn: ub(day, 8, 55)),
        now: ub(day, 13, 30),
      );
      expect(progress, closeTo(4.5 / 9, 1e-9));
    });

    test('stops at check-out once checked out', () {
      final progress = workProgress(
        workDate: day,
        shift: office,
        record: _record(checkIn: ub(day, 9), checkOut: ub(day, 16)),
        now: ub(day, 23),
      );
      expect(progress, closeTo(7 / 9, 1e-9));
    });

    test('a late start still measures from the shift start', () {
      final progress = workProgress(
        workDate: day,
        shift: office,
        record: _record(checkIn: ub(day, 10, 30)),
        now: ub(day, 12),
      );
      expect(progress, closeTo(3 / 9, 1e-9));
    });

    test('an overnight shift ends the next day', () {
      final night = _shift('20:00', '08:00');
      expect(night.overnight, isTrue);
      expect(shiftLength(night), const Duration(hours: 12));

      final afterMidnight = workProgress(
        workDate: day,
        shift: night,
        record: _record(checkIn: ub(day, 19, 50)),
        now: ub('2026-12-24', 2),
      );
      expect(afterMidnight, closeTo(6 / 12, 1e-9));

      final checkedOutNextMorning = workProgress(
        workDate: day,
        shift: night,
        record: _record(checkIn: ub(day, 20), checkOut: ub('2026-12-24', 8)),
        now: ub('2026-12-24', 9),
      );
      expect(checkedOutNextMorning, 1);
    });

    test('is clamped to 0–1', () {
      expect(
        workProgress(
          workDate: day,
          shift: office,
          record: _record(checkIn: ub(day, 8)),
          now: ub(day, 8, 30),
        ),
        0,
      );
      expect(
        workProgress(
          workDate: day,
          shift: office,
          record: _record(checkIn: ub(day, 9)),
          now: ub(day, 21),
        ),
        1,
      );
    });

    test('phase follows the punches', () {
      expect(attendancePhaseOf(null), AttendancePhase.before);
      expect(
        attendancePhaseOf(_record(checkIn: ub(day, 9))),
        AttendancePhase.working,
      );
      expect(
        attendancePhaseOf(_record(checkIn: ub(day, 9), checkOut: ub(day, 18))),
        AttendancePhase.done,
      );
    });
  });

  group('workRing shape', () {
    test('is thin at both ends and thickest at the top', () {
      expect(workRingThickness(0), closeTo(4, 1e-9));
      expect(workRingThickness(1), closeTo(4, 1e-6));
      expect(workRingThickness(0.5), closeTo(19, 1e-9));
    });

    test('shift start is read in Ulaanbaatar time', () {
      expect(shiftStartInstant(day, office), DateTime.utc(2026, 12, 23, 1));
    });
  });
}
