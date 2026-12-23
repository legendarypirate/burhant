import 'package:burhant/features/requests/requests_tab.dart';
import 'package:burhant/models/attendance.dart';
import 'package:burhant/screens/home_shell.dart';
import 'package:flutter/material.dart';

import 'attendance_fixtures.dart';

/// Fake requests that mirror mockups 06–07. Nothing here talks to an API.
final leaves = [
  LeaveRequest(
    id: 1,
    leaveType: 'paid',
    startDate: '2026-12-28',
    endDate: '2026-12-29',
    startAt: null,
    endAt: null,
    totalHours: 16,
    reason: 'Гэр бүлийн ажил',
    status: 'pending',
    reviewNote: '',
    createdAt: ub(10, 14, '2026-12-22'),
  ),
  LeaveRequest(
    id: 2,
    leaveType: 'sick',
    startDate: '2026-12-08',
    endDate: '2026-12-08',
    startAt: null,
    endAt: null,
    totalHours: 8,
    reason: 'Эмнэлэгт үзүүлэх',
    status: 'approved',
    reviewNote: '',
    createdAt: ub(18, 30, '2026-12-07'),
  ),
  LeaveRequest(
    id: 3,
    leaveType: 'unpaid',
    startDate: '2026-11-26',
    endDate: '2026-11-26',
    startAt: null,
    endAt: null,
    totalHours: 4,
    reason: 'Хувийн ажил',
    status: 'rejected',
    reviewNote: 'Ээлж дутуу байна',
    createdAt: ub(9, 2, '2026-11-24'),
  ),
];

final corrections = [
  CorrectionRequest(
    id: 1,
    workDate: '2026-12-18',
    correctionType: 'missed_check_out',
    requestedCheckInAt: null,
    requestedCheckOutAt: ub(18, 5, '2026-12-18'),
    reason: 'Утас цэнэггүй болсон',
    status: 'pending',
    reviewNote: '',
    createdAt: ub(9, 6, '2026-12-21'),
  ),
  CorrectionRequest(
    id: 2,
    workDate: '2026-12-10',
    correctionType: 'missed_check_in',
    requestedCheckInAt: ub(8, 56, '2026-12-10'),
    requestedCheckOutAt: null,
    reason: 'бүртгэхээ мартсан',
    status: 'approved',
    reviewNote: '',
    createdAt: ub(8, 59, '2026-12-11'),
  ),
  CorrectionRequest(
    id: 3,
    workDate: '2026-12-03',
    correctionType: 'missed_both',
    requestedCheckInAt: ub(9, 0, '2026-12-03'),
    requestedCheckOutAt: ub(18, 0, '2026-12-03'),
    reason: 'гадуур ажилласан',
    status: 'rejected',
    reviewNote: 'Баталгаажуулах боломжгүй',
    createdAt: ub(9, 15, '2026-12-04'),
  ),
];

/// The Хүсэлт tab inside the app shell, fed with fake data.
Widget requestsScreen({
  List<LeaveRequest>? leaveList,
  List<CorrectionRequest>? correctionList,
  bool loading = false,
  String? error,
  int initialTab = 0,
  void Function(int tab)? onCreate,
}) {
  return Scaffold(
    body: RequestsView(
      leaves: leaveList ?? leaves,
      corrections: correctionList ?? corrections,
      loading: loading,
      error: error,
      initialTab: initialTab,
      onRefresh: () async {},
      onCreate: onCreate ?? (_) {},
    ),
    bottomNavigationBar: AppNavigationBar(selectedIndex: 1, onSelected: (_) {}),
  );
}
