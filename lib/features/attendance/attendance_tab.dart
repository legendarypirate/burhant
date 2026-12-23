import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../services/location_service.dart';
import '../../services/session_store.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';
import '../notifications/notifications_screen.dart';
import '../requests/correction_form_screen.dart';
import 'attendance_history_screen.dart';

/// "Ирсэн / явсан цаг" — the punch clock plus a peek at recent days.
class AttendanceTab extends StatefulWidget {
  const AttendanceTab({super.key});

  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  final _repo = HrRepository.instance;

  TodayAttendance? _today;
  List<AttendanceRecord> _recent = const [];
  List<OfficeLocation> _offices = const [];

  bool _loading = true;
  bool _punching = false;
  String? _error;

  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() => _now = DateTime.now()),
    );
    _load();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _repo.today(),
        _repo.history(limit: 7),
        _repo.officeLocations(),
      ]);

      if (!mounted) return;
      setState(() {
        _today = results[0] as TodayAttendance;
        _recent = results[1] as List<AttendanceRecord>;
        _offices = results[2] as List<OfficeLocation>;
        _now = DateTime.now();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Ирцийн мэдээлэл авахад алдаа гарлаа';
          _loading = false;
        });
      }
    }
  }

  Future<void> _punch({required bool checkIn}) async {
    setState(() => _punching = true);

    try {
      final position = await LocationService.currentPosition();
      final record = checkIn
          ? await _repo.checkIn(
              latitude: position.latitude,
              longitude: position.longitude,
            )
          : await _repo.checkOut(
              latitude: position.latitude,
              longitude: position.longitude,
            );

      if (!mounted) return;
      setState(() {
        _today = _today == null
            ? null
            : TodayAttendance(
                workDate: _today!.workDate,
                attendance: record,
                shift: _today!.shift,
                canRegister: _today!.canRegister,
                completionPercent: _today!.completionPercent,
                hasValidBankAccount: _today!.hasValidBankAccount,
              );
      });

      showTopMessage(
        context,
        checkIn
            ? 'Ирсэн цаг ${formatTime(record.checkInAt)}-д бүртгэгдлээ'
            : 'Явсан цаг ${formatTime(record.checkOutAt)}-д бүртгэгдлээ',
      );
      _load();
    } on ApiException catch (e) {
      if (mounted) showTopMessage(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        showTopMessage(context, 'Ирц бүртгэхэд алдаа гарлаа', isError: true);
      }
    } finally {
      if (mounted) setState(() => _punching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ирц'),
        actions: [
          IconButton(
            tooltip: 'Ирцийн түүх',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AttendanceHistoryScreen(),
              ),
            ),
          ),
          const NotificationBell(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading && _today == null)
              const LoadingView()
            else if (_error != null && _today == null)
              ErrorNotice(message: _error!, onRetry: _load)
            else if (_today != null) ...[
              _ClockCard(
                now: _now,
                today: _today!,
                punching: _punching,
                onCheckIn: () => _punch(checkIn: true),
                onCheckOut: () => _punch(checkIn: false),
              ),
              const SizedBox(height: 16),
              if (!_today!.canRegister) ...[
                _GateNotice(today: _today!),
                const SizedBox(height: 16),
              ],
              _TodaySummary(today: _today!),
              const SizedBox(height: 16),
              _RecentDays(
                records: _recent,
                onSeeAll: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AttendanceHistoryScreen(),
                  ),
                ),
                onCorrect: (record) async {
                  final created = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => CorrectionFormScreen(record: record),
                    ),
                  );
                  if (created == true) _load();
                },
              ),
              if (_offices.isNotEmpty) ...[
                const SizedBox(height: 16),
                _OfficeList(offices: _offices),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ClockCard extends StatelessWidget {
  const _ClockCard({
    required this.now,
    required this.today,
    required this.punching,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  final DateTime now;
  final TodayAttendance today;
  final bool punching;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  @override
  Widget build(BuildContext context) {
    final record = today.attendance;
    final checkedIn = record?.isCheckedIn ?? false;
    final checkedOut = record?.isCheckedOut ?? false;
    final locked = !today.canRegister;

    final employee = SessionStore.instance.employee;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.brand, AppTheme.brandDark],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        children: [
          Text(
            'Сайн байна уу, ${employee?.firstName ?? ''}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Text(
            formatTime(now),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 46,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          Text(
            '${formatDayLabel(today.workDate)} · ${weekdayOf(today.workDate)} гараг',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            '${today.shift.label} · ${today.shift.hoursLabel}',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _PunchButton(
                  label: 'Ирлээ',
                  time: formatTime(record?.checkInAt),
                  icon: Icons.login,
                  done: checkedIn,
                  busy: punching,
                  onPressed: locked || checkedIn ? null : onCheckIn,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PunchButton(
                  label: 'Явлаа',
                  time: formatTime(record?.checkOutAt),
                  icon: Icons.logout,
                  done: checkedOut,
                  busy: punching,
                  onPressed:
                      locked || !checkedIn || checkedOut ? null : onCheckOut,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PunchButton extends StatelessWidget {
  const _PunchButton({
    required this.label,
    required this.time,
    required this.icon,
    required this.done,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final String time;
  final IconData icon;
  final bool done;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;

    return Material(
      color: done ? Colors.white24 : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: enabled || done ? 1 : 0.5,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                if (busy && enabled)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                else
                  Icon(
                    done ? Icons.check_circle : icon,
                    color: done ? Colors.white : AppTheme.brand,
                    size: 20,
                  ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: done ? Colors.white : AppTheme.brand,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  time,
                  style: TextStyle(
                    color: done ? Colors.white70 : AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Attendance is locked until the anket is complete enough — explain why.
class _GateNotice extends StatelessWidget {
  const _GateNotice({required this.today});

  final TodayAttendance today;

  @override
  Widget build(BuildContext context) {
    final reasons = <String>[
      if (today.completionPercent < 75)
        'Анкетаа ${today.completionPercent}%-аас 75%-д хүргэнэ үү',
      if (!today.hasValidBankAccount) 'Банкны дансаа бүрэн оруулна уу',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lock_outline, size: 18, color: AppTheme.warning),
              SizedBox(width: 8),
              Text(
                'Ирц бүртгэл хаалттай',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...reasons.map(
            (reason) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '• $reason',
                style: const TextStyle(fontSize: 13, color: AppTheme.warning),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodaySummary extends StatelessWidget {
  const _TodaySummary({required this.today});

  final TodayAttendance today;

  @override
  Widget build(BuildContext context) {
    final record = today.attendance;

    return SectionCard(
      title: today.shift.overnight ? 'Энэ ээлжийн бүртгэл' : 'Өнөөдрийн бүртгэл',
      trailing: record == null
          ? null
          : StatusChip(style: attendanceStyleOf(record.status), dense: true),
      child: Column(
        children: [
          InfoRow(label: 'Ирсэн', value: formatTime(record?.checkInAt)),
          const Divider(height: 1),
          InfoRow(label: 'Явсан', value: formatTime(record?.checkOutAt)),
          const Divider(height: 1),
          InfoRow(
            label: 'Ажилласан',
            value: formatMinutes(record?.workedMinutes),
          ),
          if ((record?.lateMinutes ?? 0) > 0) ...[
            const Divider(height: 1),
            InfoRow(
              label: 'Хоцорсон',
              value: formatMinutes(record?.lateMinutes),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentDays extends StatelessWidget {
  const _RecentDays({
    required this.records,
    required this.onSeeAll,
    required this.onCorrect,
  });

  final List<AttendanceRecord> records;
  final VoidCallback onSeeAll;
  final void Function(AttendanceRecord) onCorrect;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Сүүлийн өдрүүд',
      trailing: TextButton(onPressed: onSeeAll, child: const Text('Бүгд')),
      child: records.isEmpty
          ? const EmptyState(message: 'Бүртгэл байхгүй байна')
          : Column(
              children: [
                for (final record in records)
                  AttendanceRow(
                    record: record,
                    onCorrect: () => onCorrect(record),
                  ),
              ],
            ),
    );
  }
}

/// One day of attendance, shared with the history screen.
class AttendanceRow extends StatelessWidget {
  const AttendanceRow({super.key, required this.record, this.onCorrect});

  final AttendanceRecord record;
  final VoidCallback? onCorrect;

  @override
  Widget build(BuildContext context) {
    final incomplete = !record.isCheckedIn || !record.isCheckedOut;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDayLabel(record.workDate),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  weekdayOf(record.workDate),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatTime(record.checkInAt)} – ${formatTime(record.checkOutAt)}',
                  style: const TextStyle(fontSize: 14),
                ),
                Text(
                  formatMinutes(record.workedMinutes),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          StatusChip(style: attendanceStyleOf(record.status), dense: true),
          if (onCorrect != null && incomplete)
            IconButton(
              tooltip: 'Цаг залруулах',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_calendar_outlined, size: 18),
              onPressed: onCorrect,
            ),
        ],
      ),
    );
  }
}

class _OfficeList extends StatelessWidget {
  const _OfficeList({required this.offices});

  final List<OfficeLocation> offices;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Ирц бүртгэх байршил',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final office in offices)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: AppTheme.brand,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          office.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (office.address.isNotEmpty)
                          Text(
                            office.address,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '${office.radiusMeters}м',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
