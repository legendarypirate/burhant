import 'package:intl/intl.dart';

/// The company operates on Ulaanbaatar time (UTC+8, no DST).
/// The API sends UTC instants, so they are shifted before display.
const Duration _ubOffset = Duration(hours: 8);

DateTime toLocalUb(DateTime instant) => instant.toUtc().add(_ubOffset);

DateTime nowUb() => toLocalUb(DateTime.now());

/// "YYYY-MM-DD" for the current Ulaanbaatar day.
String todayWorkDate() => formatWorkDate(nowUb());

String formatWorkDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String currentMonth() => todayWorkDate().substring(0, 7);

/// Turns an Ulaanbaatar wall-clock date + time into the UTC instant the API
/// expects.
DateTime instantFromUb(String workDate, int hour, int minute) {
  final parts = workDate.split('-').map(int.parse).toList();
  return DateTime.utc(parts[0], parts[1], parts[2], hour, minute)
      .subtract(_ubOffset);
}

/// Night-shift checkout (03:00) entered on the work date is the next morning.
DateTime overnightAwareCheckout({
  required String workDate,
  required int hour,
  required int minute,
  DateTime? checkInAt,
}) {
  var out = instantFromUb(workDate, hour, minute);
  if (checkInAt != null && !out.isAfter(checkInAt)) {
    out = out.add(const Duration(days: 1));
  }
  return out;
}

String formatClock(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

String shiftMonth(String month, int delta) {
  final parts = month.split('-').map(int.parse).toList();
  final shifted = DateTime.utc(parts[0], parts[1] + delta, 1);
  return '${shifted.year.toString().padLeft(4, '0')}-'
      '${shifted.month.toString().padLeft(2, '0')}';
}

String formatTime(DateTime? instant) {
  if (instant == null) return '--:--';
  return DateFormat('HH:mm').format(toLocalUb(instant));
}

String formatDateTime(DateTime? instant) {
  if (instant == null) return '—';
  return DateFormat('MM/dd HH:mm').format(toLocalUb(instant));
}

/// Renders a plain YYYY-MM-DD string without timezone shifting.
String formatDayLabel(String workDate) {
  final parts = workDate.split('-');
  if (parts.length != 3) return workDate;
  return '${parts[1]}/${parts[2]}';
}

const List<String> weekdayLabels = [
  'Да',
  'Мя',
  'Лх',
  'Пү',
  'Ба',
  'Бя',
  'Ня',
];

const List<String> weekdayFullLabels = [
  'Даваа',
  'Мягмар',
  'Лхагва',
  'Пүрэв',
  'Баасан',
  'Бямба',
  'Ням',
];

/// "12-р сарын 23, Лхагва, 14:51" for an instant, in Ulaanbaatar time.
String formatLongDateTime(DateTime instant) {
  final local = toLocalUb(instant);
  return '${local.month}-р сарын ${local.day}, '
      '${weekdayFullLabels[local.weekday - 1]}, '
      '${formatClock(local.hour, local.minute)}';
}

/// Shows only the last four digits of an account number: "•••• 1234".
String maskAccountNumber(String number) {
  final digits = number.trim();
  if (digits.isEmpty) return '';
  if (digits.length <= 4) return digits;
  return '•••• ${digits.substring(digits.length - 4)}';
}

String weekdayOf(String workDate) {
  final parts = workDate.split('-').map(int.parse).toList();
  final date = DateTime.utc(parts[0], parts[1], parts[2]);
  return weekdayLabels[date.weekday - 1];
}

String formatMinutes(int? minutes) {
  if (minutes == null) return '—';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$restм';
  return rest == 0 ? '$hoursц' : '$hoursц $restм';
}

String formatHours(num? hours) {
  if (hours == null) return '—';
  final rounded = (hours * 100).round() / 100;
  final text = rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(2);
  return '$textц';
}

int minutesOfClock(String time) {
  final parts = time.split(':');
  final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 0;
  final minute = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
  return hour * 60 + minute;
}

bool isOvernightShift(String startTime, String endTime) =>
    minutesOfClock(endTime) <= minutesOfClock(startTime);

String formatShiftRange(String startTime, String endTime) {
  final start = startTime.length >= 5 ? startTime.substring(0, 5) : startTime;
  final end = endTime.length >= 5 ? endTime.substring(0, 5) : endTime;
  return isOvernightShift(start, end) ? '$start–$end (+1 өдөр)' : '$start–$end';
}

String monthLabel(String month) {
  final parts = month.split('-');
  return '${parts[0]} оны ${int.parse(parts[1])} сар';
}
