import '../../models/attendance.dart';
import '../../theme/formatters.dart';

/// Where the employee is in today's attendance.
enum AttendancePhase { before, working, done }

AttendancePhase attendancePhaseOf(AttendanceRecord? record) {
  if (record == null || !record.isCheckedIn) return AttendancePhase.before;
  if (!record.isCheckedOut) return AttendancePhase.working;
  return AttendancePhase.done;
}

/// The UTC instant the shift for [workDate] starts, read as Ulaanbaatar time.
DateTime shiftStartInstant(String workDate, Shift shift) {
  final minutes = minutesOfClock(shift.startTime);
  return instantFromUb(workDate, minutes ~/ 60, minutes % 60);
}

/// Length of the shift. An end at or before the start is the next day.
Duration shiftLength(Shift shift) {
  var minutes = minutesOfClock(shift.endTime) - minutesOfClock(shift.startTime);
  if (minutes <= 0) minutes += 24 * 60;
  return Duration(minutes: minutes);
}

/// How far through the shift the work-day ring is filled, 0–1.
///
/// - not checked in: 0
/// - working: (now − shift start) / shift length
/// - checked out: (check-out − shift start) / shift length
double workProgress({
  required String workDate,
  required Shift shift,
  required AttendanceRecord? record,
  required DateTime now,
}) {
  final phase = attendancePhaseOf(record);
  if (phase == AttendancePhase.before) return 0;

  final start = shiftStartInstant(workDate, shift);
  final end = phase == AttendancePhase.done ? record!.checkOutAt! : now;
  final length = shiftLength(shift).inSeconds;
  if (length <= 0) return 0;

  final elapsed = end.toUtc().difference(start).inSeconds;
  return (elapsed / length).clamp(0.0, 1.0);
}
