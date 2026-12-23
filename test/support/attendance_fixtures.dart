import 'package:burhant/features/attendance/attendance_hero.dart';
import 'package:burhant/features/attendance/attendance_tab.dart';
import 'package:burhant/models/attendance.dart';
import 'package:burhant/screens/home_shell.dart';
import 'package:burhant/theme/formatters.dart';
import 'package:burhant/widgets/app_widgets.dart';
import 'package:flutter/material.dart';

/// Fake data only — mirrors the mockups. Nothing here talks to an API.
const workDate = '2026-12-23';

DateTime ub(int hour, int minute, [String date = workDate]) =>
    instantFromUb(date, hour, minute);

const officeShift = Shift(
  startTime: '09:00',
  endTime: '18:00',
  scheduleType: 'office_8h',
  dailyWorkHours: 8,
  overnight: false,
);

const nightShift = Shift(
  startTime: '20:00',
  endTime: '08:00',
  scheduleType: 'shift_12h',
  dailyWorkHours: 12,
  overnight: true,
);

AttendanceRecord record({
  DateTime? checkIn,
  DateTime? checkOut,
  String status = 'present',
  int late = 0,
  int? worked,
  String date = workDate,
}) => AttendanceRecord(
  id: 1,
  workDate: date,
  checkInAt: checkIn,
  checkOutAt: checkOut,
  status: status,
  lateMinutes: late,
  workedMinutes: worked,
);

TodayAttendance today({
  AttendanceRecord? attendance,
  bool canRegister = true,
  int completion = 92,
  bool bank = true,
  Shift shift = officeShift,
}) => TodayAttendance(
  workDate: workDate,
  attendance: attendance,
  shift: shift,
  canRegister: canRegister,
  completionPercent: completion,
  hasValidBankAccount: bank,
);

/// The four states from mockups 02–05.
class AttendanceState {
  const AttendanceState(this.name, this.now, this.today);

  final String name;
  final DateTime now;
  final TodayAttendance today;
}

final before = AttendanceState('02-attendance-before', ub(8, 52), today());

final working = AttendanceState(
  '03-attendance-working',
  ub(14, 51),
  today(
    attendance: record(checkIn: ub(9, 12), status: 'late', late: 12),
  ),
);

final after = AttendanceState(
  '04-attendance-after',
  ub(18, 5),
  today(
    attendance: record(
      checkIn: ub(9, 12),
      checkOut: ub(18, 4),
      status: 'late',
      late: 12,
      worked: 472,
    ),
  ),
);

final locked = AttendanceState(
  '05-attendance-locked',
  ub(8, 52),
  today(canRegister: false, completion: 60, bank: false),
);

final allStates = [before, working, after, locked];

/// Working a night shift (20:00–08:00), seen at 02:00 the next morning.
final nightWorking = AttendanceState(
  '03b-attendance-working-night',
  ub(2, 0, '2026-12-24'),
  today(
    shift: nightShift,
    attendance: record(checkIn: ub(19, 55)),
  ),
);

final recentDays = [
  record(
    date: '2026-12-22',
    checkIn: ub(8, 55, '2026-12-22'),
    checkOut: ub(18, 4, '2026-12-22'),
    worked: 489,
  ),
  record(
    date: '2026-12-21',
    checkIn: ub(8, 58, '2026-12-21'),
    checkOut: ub(18, 1, '2026-12-21'),
    worked: 483,
  ),
  record(date: '2026-12-18', checkIn: ub(8, 57, '2026-12-18')),
  record(
    date: '2026-12-17',
    checkIn: ub(9, 20, '2026-12-17'),
    checkOut: ub(18, 0, '2026-12-17'),
    status: 'late',
    late: 20,
    worked: 460,
  ),
];

const offices = [
  OfficeLocation(
    id: 1,
    name: 'Төв оффис',
    latitude: 47.9,
    longitude: 106.9,
    radiusMeters: 150,
    address: 'Улаанбаатар (жишээ хаяг)',
  ),
];

/// The Ирц screen as the app lays it out, fed with fake data. The bell is a
/// stand-in: the real one asks the API for the unread count.
Widget attendanceScreen(
  AttendanceState state, {
  bool punching = false,
  VoidCallback? onCheckIn,
  VoidCallback? onCheckOut,
  void Function(AttendanceRecord)? onCorrect,
  int unread = 2,
}) {
  return Scaffold(
    body: StatusBarScrim(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          AttendanceHero(
            firstName: 'Бат',
            now: state.now,
            today: state.today,
            punching: punching,
            onCheckIn: onCheckIn ?? () {},
            onCheckOut: onCheckOut ?? () {},
            actions: [
              IconButton(
                tooltip: 'Ирцийн түүх',
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: () {},
              ),
              IconButton(
                tooltip: 'Мэдэгдэл',
                onPressed: () {},
                icon: UnreadBadge(
                  count: unread,
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
            ],
          ),
          AttendanceBody(
            today: state.today,
            recent: recentDays,
            offices: offices,
            onSeeAll: () {},
            onCorrect: onCorrect ?? (_) {},
          ),
        ],
      ),
    ),
    bottomNavigationBar: AppNavigationBar(selectedIndex: 0, onSelected: (_) {}),
  );
}
