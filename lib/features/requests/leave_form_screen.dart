import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';

/// "Чөлөөний хүсэлт" — full-day or hourly leave.
class LeaveFormScreen extends StatefulWidget {
  const LeaveFormScreen({super.key});

  @override
  State<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

const _leaveTypes = [
  ('paid', 'Цалинтай чөлөө'),
  ('unpaid', 'Цалингүй чөлөө'),
  ('sick', 'Өвчний чөлөө'),
];

class _LeaveFormScreenState extends State<LeaveFormScreen> {
  final _reasonController = TextEditingController();

  String _leaveType = 'paid';
  late String _startDate = todayWorkDate();
  late String _endDate = todayWorkDate();
  bool _hourly = false;
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 13, minute: 0);

  double? _previewHours;
  Timer? _previewDebounce;
  bool _submitting = false;
  String? _error;

  bool get _singleDay => _startDate == _endDate;

  @override
  void initState() {
    super.initState();
    _schedulePreview();
  }

  @override
  void dispose() {
    _previewDebounce?.cancel();
    _reasonController.dispose();
    super.dispose();
  }

  void _schedulePreview() {
    _previewDebounce?.cancel();
    _previewDebounce = Timer(const Duration(milliseconds: 350), _preview);
  }

  Future<void> _preview() async {
    try {
      final hours = await HrRepository.instance.previewLeaveHours(
        leaveType: _leaveType,
        startDate: _startDate,
        endDate: _endDate,
        startAt: _hourlyStartAt,
        endAt: _hourlyEndAt,
      );
      if (mounted) setState(() => _previewHours = hours);
    } catch (_) {
      if (mounted) setState(() => _previewHours = null);
    }
  }

  DateTime? get _hourlyStartAt => _hourly && _singleDay
      ? instantFromUb(_startDate, _startTime.hour, _startTime.minute)
      : null;

  DateTime? get _hourlyEndAt => _hourly && _singleDay
      ? instantFromUb(_endDate, _endTime.hour, _endTime.minute)
      : null;

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _startDate : _endDate;
    final parts = current.split('-').map(int.parse).toList();

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(parts[0], parts[1], parts[2]),
      firstDate: DateTime(nowUb().year - 1),
      lastDate: DateTime(nowUb().year + 1, 12, 31),
      helpText: isStart ? 'Эхлэх огноо' : 'Дуусах огноо',
    );
    if (picked == null) return;

    final value = formatWorkDate(picked);
    setState(() {
      if (isStart) {
        _startDate = value;
        if (_endDate.compareTo(value) < 0) _endDate = value;
      } else {
        _endDate = value;
        if (value.compareTo(_startDate) < 0) _startDate = value;
      }
      if (!_singleDay) _hourly = false;
    });
    _schedulePreview();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
      helpText: isStart ? 'Эхлэх цаг' : 'Дуусах цаг',
    );
    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
    _schedulePreview();
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Шалтгаанаа бичнэ үү');
      return;
    }
    if (_hourly && _singleDay) {
      final start = _startTime.hour * 60 + _startTime.minute;
      final end = _endTime.hour * 60 + _endTime.minute;
      if (end <= start) {
        setState(() => _error = 'Дуусах цаг эхлэх цагаас хойш байх ёстой');
        return;
      }
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await HrRepository.instance.createLeaveRequest(
        leaveType: _leaveType,
        startDate: _startDate,
        endDate: _endDate,
        reason: reason,
        startAt: _hourlyStartAt,
        endAt: _hourlyEndAt,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
      showTopMessage(context, 'Чөлөөний хүсэлт илгээгдлээ');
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
      appBar: AppBar(title: const Text('Чөлөө хүсэх')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null) ...[
              ErrorNotice(message: _error!),
              const SizedBox(height: 16),
            ],

            SectionCard(
              title: 'Төрөл',
              child: Column(
                children: [
                  for (final type in _leaveTypes)
                    _OptionTile(
                      label: type.$2,
                      selected: _leaveType == type.$1,
                      onTap: () {
                        setState(() => _leaveType = type.$1);
                        _schedulePreview();
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            SectionCard(
              title: 'Хугацаа',
              child: Column(
                children: [
                  _PickerTile(
                    label: 'Эхлэх огноо',
                    value: _startDate,
                    icon: Icons.event_outlined,
                    onTap: () => _pickDate(isStart: true),
                  ),
                  const Divider(height: 1),
                  _PickerTile(
                    label: 'Дуусах огноо',
                    value: _endDate,
                    icon: Icons.event_available_outlined,
                    onTap: () => _pickDate(isStart: false),
                  ),
                  if (_singleDay) ...[
                    const Divider(height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Цагийн чөлөө',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: const Text(
                        'Өдрийн зарим хугацаанд',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: Switch(
                        value: _hourly,
                        onChanged: (value) {
                          setState(() => _hourly = value);
                          _schedulePreview();
                        },
                      ),
                    ),
                    if (_hourly) ...[
                      _PickerTile(
                        label: 'Эхлэх цаг',
                        value: formatClock(_startTime.hour, _startTime.minute),
                        icon: Icons.schedule_outlined,
                        onTap: () => _pickTime(isStart: true),
                      ),
                      const Divider(height: 1),
                      _PickerTile(
                        label: 'Дуусах цаг',
                        value: formatClock(_endTime.hour, _endTime.minute),
                        icon: Icons.schedule_outlined,
                        onTap: () => _pickTime(isStart: false),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.info.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.timelapse_outlined,
                    size: 18,
                    color: AppTheme.info,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Тооцоолсон чөлөөний цаг',
                      style: TextStyle(fontSize: 13, color: AppTheme.info),
                    ),
                  ),
                  Text(
                    _previewHours == null ? '—' : formatHours(_previewHours),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.info,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            SectionCard(
              title: 'Шалтгаан',
              child: TextField(
                controller: _reasonController,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Чөлөө хүсэх шалтгаанаа бичнэ үү',
                ),
              ),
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

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? AppTheme.brand : AppTheme.textMuted,
        size: 20,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, size: 20, color: AppTheme.brand),
      title: Text(label, style: const TextStyle(fontSize: 14)),
      trailing: Text(
        value,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}
