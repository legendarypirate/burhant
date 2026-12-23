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
    final checkOutLabel = _checkoutIsNextDay
        ? '${formatClock(_checkOutTime.hour, _checkOutTime.minute)} (+1 өдөр)'
        : formatClock(_checkOutTime.hour, _checkOutTime.minute);

    return Scaffold(
      appBar: AppBar(title: const AppBarTitle('Цаг залруулах')),
      // Scrolls to the screen edge; the home-bar space is in the padding.
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTheme.gutter,
          8,
          AppTheme.gutter,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [

          SectionCard(
            title: 'Өдөр',
            child: PickerRow(
              label: '$_workDate · ${weekdayOf(_workDate)} гараг',
              value: '',
              icon: Icons.event_outlined,
              onTap: _pickDate,
            ),
          ),
          const SizedBox(height: 16),

          SectionCard(
            title: 'Юуг залруулах',
            child: Column(
              children: [
                for (final type in _correctionTypes)
                  OptionRow(
                    label: type.$2,
                    selected: _correctionType == type.$1,
                    onTap: () => setState(() => _correctionType = type.$1),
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
                  PickerRow(
                    label: 'Ирсэн цаг',
                    value: formatClock(
                      _checkInTime.hour,
                      _checkInTime.minute,
                    ),
                    icon: Icons.login_rounded,
                    onTap: () => _pickTime(isCheckIn: true),
                  ),
                if (_needsCheckIn && _needsCheckOut) const Divider(),
                if (_needsCheckOut)
                  PickerRow(
                    label: 'Явсан цаг',
                    value: checkOutLabel,
                    icon: Icons.logout_rounded,
                    onTap: () => _pickTime(isCheckIn: false),
                  ),
              ],
            ),
          ),
          if (_checkoutIsNextDay) ...[
            const SizedBox(height: 12),
            const NoticePanel(
              tone: NoticeTone.info,
              icon: Icons.nights_stay_outlined,
              lines: [
                'Явсан цаг ирсэн цагаас өмнө тул маргаашийн өглөө '
                    '(+1 өдөр) гэж бүртгэнэ. Ирц нь сонгосон өдөрт хамаарна.',
              ],
            ),
          ],
          const SizedBox(height: 20),

          LabeledField(
            label: 'Шалтгаан',
            child: TextField(
              controller: _reasonController,
              maxLines: 4,
              maxLength: 500,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(
                hintText: 'Яагаад цаг бүртгэгдээгүйг тайлбарлана уу',
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Зөвхөн сүүлийн 14 хоногийн ирцийг залруулах боломжтой. '
            'Хүсэлтийг хүний нөөц хянаж баталгаажуулна.',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 20),

          // Shown next to the button the user just pressed.
          if (_error != null) ...[
            ErrorNotice(message: _error!),
            const SizedBox(height: 16),
          ],
          PrimaryButton(
            label: 'Хүсэлт илгээх',
            loading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
