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
import 'attendance_hero.dart';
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
    // One request at a time: a second tap while punching is ignored.
    if (_punching) return;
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

  void _openHistory() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AttendanceHistoryScreen()));
  }

  Future<void> _openCorrection(AttendanceRecord record) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CorrectionFormScreen(record: record)),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final firstName = SessionStore.instance.employee?.firstName ?? '';
    final actions = [
      IconButton(
        tooltip: 'Ирцийн түүх',
        icon: const Icon(Icons.calendar_today_outlined),
        onPressed: _openHistory,
      ),
      const NotificationBell(),
    ];

    return Scaffold(
      body: StatusBarScrim(
        child: RefreshIndicator(
          onRefresh: _load,
          edgeOffset: MediaQuery.paddingOf(context).top,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (_today != null)
                AttendanceHero(
                  firstName: firstName,
                  now: _now,
                  today: _today!,
                  punching: _punching,
                  onCheckIn: () => _punch(checkIn: true),
                  onCheckOut: () => _punch(checkIn: false),
                  actions: actions,
                )
              else
                AttendancePanel(
                  children: [
                    AttendanceHeader(
                      firstName: firstName,
                      now: _now,
                      actions: actions,
                    ),
                    if (_loading)
                      const LoadingView()
                    else if (_error != null) ...[
                      const SizedBox(height: 20),
                      ErrorNotice(message: _error!, onRetry: _load),
                    ],
                  ],
                ),
              if (_today != null)
                AttendanceBody(
                  today: _today!,
                  recent: _recent,
                  offices: _offices,
                  onSeeAll: _openHistory,
                  onCorrect: _openCorrection,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything under the white panel: gate notice, recent days, offices.
class AttendanceBody extends StatelessWidget {
  const AttendanceBody({
    super.key,
    required this.today,
    required this.recent,
    required this.offices,
    required this.onSeeAll,
    required this.onCorrect,
  });

  final TodayAttendance today;
  final List<AttendanceRecord> recent;
  final List<OfficeLocation> offices;
  final VoidCallback onSeeAll;
  final void Function(AttendanceRecord) onCorrect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.gutter,
        24,
        AppTheme.gutter,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!today.canRegister) ...[
            GateNotice(today: today),
            const SizedBox(height: 26),
          ],
          _RecentDays(
            records: recent,
            onSeeAll: onSeeAll,
            onCorrect: onCorrect,
          ),
          if (offices.isNotEmpty) ...[
            const SizedBox(height: 26),
            _OfficeList(offices: offices),
          ],
        ],
      ),
    );
  }
}

/// Attendance is locked until the anket is complete enough — explain why.
class GateNotice extends StatelessWidget {
  const GateNotice({super.key, required this.today});

  final TodayAttendance today;

  @override
  Widget build(BuildContext context) {
    final reasons = <String>[
      if (today.completionPercent < 75)
        'Анкетаа ${today.completionPercent}%-аас 75%-д хүргэнэ үү',
      if (!today.hasValidBankAccount) 'Банкны дансаа бүрэн оруулна уу',
    ];

    return NoticePanel(
      tone: NoticeTone.warning,
      icon: Icons.lock_outline_rounded,
      title: 'Ирц бүртгэл хаалттай',
      lines: reasons,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Сүүлийн өдрүүд',
          trailing: TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(left: 20),
            ),
            child: const Text('Бүгд'),
          ),
        ),
        if (records.isEmpty)
          const EmptyState(message: 'Бүртгэл байхгүй байна')
        else
          for (final record in records)
            AttendanceRow(record: record, onCorrect: () => onCorrect(record)),
      ],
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
    // Fits "12/22" in tabular figures on one line at any text scale.
    final dateWidth = MediaQuery.textScalerOf(context).scale(54);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: dateWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDayLabel(record.workDate),
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 22 / 16,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
                Text(
                  weekdayOf(record.workDate),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 14,
                    height: 18 / 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatTime(record.checkInAt)} – ${formatTime(record.checkOutAt)}',
                  style: const TextStyle(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w500,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
                Text(
                  formatMinutes(record.workedMinutes),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 14,
                    height: 18 / 14,
                  ),
                ),
                if (onCorrect != null && incomplete)
                  TextButton.icon(
                    onPressed: onCorrect,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Цаг залруулах'),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: StatusChip(
              style: attendanceStyleOf(record.status),
              dense: true,
            ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Ирц бүртгэх байршил'),
        const SizedBox(height: 10),
        for (final office in offices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 24,
                  color: AppTheme.brand,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        office.name,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (office.address.isNotEmpty)
                        Text(
                          office.address,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 14,
                            height: 20 / 14,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${office.radiusMeters}м',
                  semanticsLabel: '${office.radiusMeters} метрийн радиус',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
