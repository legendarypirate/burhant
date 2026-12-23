import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';

/// "Цаг залруулах" — asks HR to fill in a missed punch.
class CorrectionFormScreen extends StatefulWidget {
  const CorrectionFormScreen({super.key, this.record});

  /// When opened from a day row, the form pre-selects that day and the
  /// punches that are actually missing.
  final AttendanceRecord? record;

  @override
  State<CorrectionFormScreen> createState() => _CorrectionFormScreenState();
}

/// Corrections are only accepted for the recent past — mirrors the API window.
const int _correctionWindowDays = 14;

const _correctionTypes = [
  ('missed_check_in', 'Ирсэн цаг'),
  ('missed_check_out', 'Явсан цаг'),
  ('missed_both', 'Ирсэн ба явсан цаг'),
];

class _CorrectionFormScreenState extends State<CorrectionFormScreen> {
  final _reasonController = TextEditingController();

  late String _workDate;
  late String _correctionType;
  TimeOfDay _checkInTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _checkOutTime = const TimeOfDay(hour: 18, minute: 0);

  bool _submitting = false;
  String? _error;

  bool get _needsCheckIn => _correctionType != 'missed_check_out';
  bool get _needsCheckOut => _correctionType != 'missed_check_in';

  DateTime? get _checkInInstant {
    if (_needsCheckIn) {
      return instantFromUb(_workDate, _checkInTime.hour, _checkInTime.minute);
    }
    return widget.record?.checkInAt;
  }

  DateTime get _checkOutInstant => overnightAwareCheckout(
        workDate: _workDate,
        hour: _checkOutTime.hour,
        minute: _checkOutTime.minute,
        checkInAt: _checkInInstant,
      );

  bool get _checkoutIsNextDay {
    final inn = _checkInInstant;
    if (!_needsCheckOut || inn == null) return false;
    final inLocal = toLocalUb(inn);
    final inMin = inLocal.hour * 60 + inLocal.minute;
    final outMin = _checkOutTime.hour * 60 + _checkOutTime.minute;
    return outMin <= inMin;
  }

  @override
  void initState() {
    super.initState();

    final record = widget.record;
    _workDate = record?.workDate ?? todayWorkDate();

    if (record == null) {
      _correctionType = 'missed_both';
    } else if (!record.isCheckedIn && !record.isCheckedOut) {
      _correctionType = 'missed_both';
    } else if (!record.isCheckedIn) {
      _correctionType = 'missed_check_in';
    } else {
      _correctionType = 'missed_check_out';
    }

    if (record?.checkInAt != null) {
      final local = toLocalUb(record!.checkInAt!);
      _checkInTime = TimeOfDay(hour: local.hour, minute: local.minute);
    }
    if (record?.checkOutAt != null) {
      final local = toLocalUb(record!.checkOutAt!);
      _checkOutTime = TimeOfDay(hour: local.hour, minute: local.minute);
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final parts = _workDate.split('-').map(int.parse).toList();
    final today = nowUb();

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(parts[0], parts[1], parts[2]),
      firstDate: today.subtract(const Duration(days: _correctionWindowDays)),
      lastDate: DateTime(today.year, today.month, today.day),
      helpText: 'Залруулах өдөр',
    );
    if (picked == null) return;

    setState(() => _workDate = formatWorkDate(picked));
  }

  Future<void> _pickTime({required bool isCheckIn}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isCheckIn ? _checkInTime : _checkOutTime,
      helpText: isCheckIn ? 'Ирсэн цаг' : 'Явсан цаг',
    );
    if (picked == null) return;

    setState(() {
      if (isCheckIn) {
        _checkInTime = picked;
      } else {
        _checkOutTime = picked;
      }
    });
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Шалтгаанаа бичнэ үү');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await HrRepository.instance.createCorrection(
        workDate: _workDate,
        correctionType: _correctionType,
        reason: reason,
        requestedCheckInAt: _needsCheckIn ? _checkInInstant : null,
        requestedCheckOutAt: _needsCheckOut ? _checkOutInstant : null,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
      showTopMessage(context, 'Залруулгын хүсэлт илгээгдлээ');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Хүсэлт илгээхэд алдаа гарлаа');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Цаг залруулах')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null) ...[
              ErrorNotice(message: _error!),
              const SizedBox(height: 16),
            ],

            SectionCard(
              title: 'Өдөр',
              child: ListTile(
                onTap: _pickDate,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.event_outlined,
                  size: 20,
                  color: AppTheme.brand,
                ),
                title: Text(
                  '$_workDate · ${weekdayOf(_workDate)} гараг',
                  style: const TextStyle(fontSize: 14),
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
            const SizedBox(height: 16),

            SectionCard(
              title: 'Юуг залруулах',
              child: Column(
                children: [
                  for (final type in _correctionTypes)
                    ListTile(
                      onTap: () => setState(() => _correctionType = type.$1),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        _correctionType == type.$1
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 20,
                        color: _correctionType == type.$1
                            ? AppTheme.brand
                            : AppTheme.textMuted,
                      ),
                      title: Text(
                        type.$2,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: _correctionType == type.$1
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            SectionCard(
              title: 'Цаг',
              child: Column(
                children: [
                  if (_needsCheckIn)
                    ListTile(
                      onTap: () => _pickTime(isCheckIn: true),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.login,
                        size: 20,
                        color: AppTheme.brand,
                      ),
                      title: const Text(
                        'Ирсэн цаг',
                        style: TextStyle(fontSize: 14),
                      ),
                      trailing: Text(
                        formatClock(_checkInTime.hour, _checkInTime.minute),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (_needsCheckIn && _needsCheckOut) const Divider(height: 1),
                  if (_needsCheckOut)
                    ListTile(
                      onTap: () => _pickTime(isCheckIn: false),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.logout,
                        size: 20,
                        color: AppTheme.brand,
                      ),
                      title: const Text(
                        'Явсан цаг',
                        style: TextStyle(fontSize: 14),
                      ),
                      trailing: Text(
                        _checkoutIsNextDay
                            ? '${formatClock(_checkOutTime.hour, _checkOutTime.minute)} (+1 өдөр)'
                            : formatClock(
                                _checkOutTime.hour,
                                _checkOutTime.minute,
                              ),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_checkoutIsNextDay) ...[
              const SizedBox(height: 8),
              const Text(
                'Явсан цаг ирсэн цагаас өмнө тул маргаашийн өглөө '
                '(+1 өдөр) гэж бүртгэнэ. Ирц нь сонгосон өдөрт хамаарна.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),

            SectionCard(
              title: 'Шалтгаан',
              child: TextField(
                controller: _reasonController,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Яагаад цаг бүртгэгдээгүйг тайлбарлана уу',
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Зөвхөн сүүлийн 14 хоногийн ирцийг залруулах боломжтой. '
              'Хүсэлтийг хүний нөөц хянаж баталгаажуулна.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 24),

            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text('Хүсэлт илгээх'),
            ),
          ],
        ),
      ),
    );
  }
}
