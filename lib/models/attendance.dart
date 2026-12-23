import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/formatters.dart';

int? _asInt(dynamic value) =>
    value == null ? null : (value is num ? value.toInt() : int.tryParse('$value'));

DateTime? _asInstant(dynamic value) =>
    value == null ? null : DateTime.tryParse('$value');

/// Shared vocabulary for every status the API can return.
class StatusStyle {
  const StatusStyle(this.label, this.color);
  final String label;
  final Color color;
}

const Map<String, StatusStyle> attendanceStatusStyles = {
  'present': StatusStyle('Хэвийн', AppTheme.success),
  'late': StatusStyle('Хоцорсон', AppTheme.warning),
  'absent': StatusStyle('Тасалсан', AppTheme.danger),
  'leave': StatusStyle('Чөлөө', AppTheme.info),
  'half_day': StatusStyle('Хагас өдөр', AppTheme.warning),
};

const Map<String, StatusStyle> reviewStatusStyles = {
  'pending': StatusStyle('Хүлээгдэж буй', AppTheme.warning),
  'approved': StatusStyle('Зөвшөөрсөн', AppTheme.success),
  'rejected': StatusStyle('Татгалзсан', AppTheme.danger),
};

StatusStyle attendanceStyleOf(String status) =>
    attendanceStatusStyles[status] ??
    const StatusStyle('Тодорхойгүй', AppTheme.textMuted);

StatusStyle reviewStyleOf(String status) =>
    reviewStatusStyles[status] ??
    const StatusStyle('Тодорхойгүй', AppTheme.textMuted);

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.workDate,
    required this.checkInAt,
    required this.checkOutAt,
    required this.status,
    required this.lateMinutes,
    required this.workedMinutes,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: _asInt(json['id']) ?? 0,
      workDate: '${json['workDate']}',
      checkInAt: _asInstant(json['checkInAt']),
      checkOutAt: _asInstant(json['checkOutAt']),
      status: '${json['status'] ?? 'present'}',
      lateMinutes: _asInt(json['lateMinutes']),
      workedMinutes: _asInt(json['workedMinutes']),
    );
  }

  final int id;
  final String workDate;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final String status;
  final int? lateMinutes;
  final int? workedMinutes;

  bool get isCheckedIn => checkInAt != null;
  bool get isCheckedOut => checkOutAt != null;
}

class Shift {
  const Shift({
    required this.startTime,
    required this.endTime,
    required this.scheduleType,
    required this.dailyWorkHours,
    required this.overnight,
  });

  factory Shift.fromJson(Map<String, dynamic> json) {
    final startTime = '${json['startTime'] ?? '09:00'}';
    final endTime = '${json['endTime'] ?? '18:00'}';
    return Shift(
      startTime: startTime,
      endTime: endTime,
      scheduleType: '${json['scheduleType'] ?? 'office_8h'}',
      dailyWorkHours: (json['dailyWorkHours'] as num?)?.toDouble() ?? 8,
      overnight: json['overnight'] == true || isOvernightShift(startTime, endTime),
    );
  }

  final String startTime;
  final String endTime;
  final String scheduleType;
  final double dailyWorkHours;
  final bool overnight;

  String get daysLabel {
    switch (scheduleType) {
      case 'shift_12h':
        return 'Өдөр бүр';
      case 'rotation':
        return 'Ротац';
      default:
        return 'Даваа–Баасан';
    }
  }

  String get hoursLabel => formatShiftRange(startTime, endTime);

  String get label => overnight ? '$daysLabel · шөнийн ээлж' : daysLabel;
}

class TodayAttendance {
  const TodayAttendance({
    required this.workDate,
    required this.attendance,
    required this.shift,
    required this.canRegister,
    required this.completionPercent,
    required this.hasValidBankAccount,
  });

  factory TodayAttendance.fromJson(Map<String, dynamic> json) {
    final completion = json['completion'] as Map<String, dynamic>? ?? const {};
    return TodayAttendance(
      workDate: '${json['workDate']}',
      attendance: json['attendance'] == null
          ? null
          : AttendanceRecord.fromJson(
              json['attendance'] as Map<String, dynamic>,
            ),
      shift: Shift.fromJson(json['shift'] as Map<String, dynamic>? ?? const {}),
      canRegister: json['canRegister'] == true,
      completionPercent: _asInt(completion['percent']) ?? 0,
      hasValidBankAccount: completion['hasValidBankAccount'] == true,
    );
  }

  final String workDate;
  final AttendanceRecord? attendance;
  final Shift shift;
  final bool canRegister;
  final int completionPercent;
  final bool hasValidBankAccount;
}

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.startAt,
    required this.endAt,
    required this.totalHours,
    required this.reason,
    required this.status,
    required this.reviewNote,
    required this.createdAt,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: _asInt(json['id']) ?? 0,
      leaveType: '${json['leaveType']}',
      startDate: '${json['startDate']}',
      endDate: '${json['endDate']}',
      startAt: _asInstant(json['startAt']),
      endAt: _asInstant(json['endAt']),
      totalHours: (json['totalHours'] as num?)?.toDouble() ?? 0,
      reason: '${json['reason'] ?? ''}',
      status: '${json['status'] ?? 'pending'}',
      reviewNote: '${json['reviewNote'] ?? ''}',
      createdAt: _asInstant(json['createdAt']),
    );
  }

  final int id;
  final String leaveType;
  final String startDate;
  final String endDate;
  final DateTime? startAt;
  final DateTime? endAt;
  final double totalHours;
  final String reason;
  final String status;
  final String reviewNote;
  final DateTime? createdAt;

  String get typeLabel => const {
        'paid': 'Цалинтай',
        'unpaid': 'Цалингүй',
        'sick': 'Өвчтэй',
      }[leaveType] ??
      leaveType;
}

class CorrectionRequest {
  const CorrectionRequest({
    required this.id,
    required this.workDate,
    required this.correctionType,
    required this.requestedCheckInAt,
    required this.requestedCheckOutAt,
    required this.reason,
    required this.status,
    required this.reviewNote,
    required this.createdAt,
  });

  factory CorrectionRequest.fromJson(Map<String, dynamic> json) {
    return CorrectionRequest(
      id: _asInt(json['id']) ?? 0,
      workDate: '${json['workDate']}',
      correctionType: '${json['correctionType']}',
      requestedCheckInAt: _asInstant(json['requestedCheckInAt']),
      requestedCheckOutAt: _asInstant(json['requestedCheckOutAt']),
      reason: '${json['reason'] ?? ''}',
      status: '${json['status'] ?? 'pending'}',
      reviewNote: '${json['reviewNote'] ?? ''}',
      createdAt: _asInstant(json['createdAt']),
    );
  }

  final int id;
  final String workDate;
  final String correctionType;
  final DateTime? requestedCheckInAt;
  final DateTime? requestedCheckOutAt;
  final String reason;
  final String status;
  final String reviewNote;
  final DateTime? createdAt;

  String get typeLabel => const {
        'missed_check_in': 'Ирсэн цаг',
        'missed_check_out': 'Явсан цаг',
        'missed_both': 'Ирсэн ба явсан',
      }[correctionType] ??
      correctionType;
}

class OfficeLocation {
  const OfficeLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.address,
  });

  factory OfficeLocation.fromJson(Map<String, dynamic> json) {
    return OfficeLocation(
      id: _asInt(json['id']) ?? 0,
      name: '${json['name']}',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusMeters: _asInt(json['radiusMeters']) ?? 150,
      address: '${json['address'] ?? ''}',
    );
  }

  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final int radiusMeters;
  final String address;
}
