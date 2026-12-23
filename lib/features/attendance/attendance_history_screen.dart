import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';
import '../requests/correction_form_screen.dart';
import 'attendance_tab.dart' show AttendanceRow;

/// Month-by-month attendance history with a totals strip.
class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  String _month = currentMonth();
  List<AttendanceRecord> _records = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final records = await HrRepository.instance.history(month: _month);
      if (mounted) {
        setState(() {
          _records = records;
          _loading = false;
        });
      }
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
          _error = 'Түүх авахад алдаа гарлаа';
          _loading = false;
        });
      }
    }
  }

  void _shift(int delta) {
    final next = shiftMonth(_month, delta);
    if (next.compareTo(currentMonth()) > 0) return;
    setState(() => _month = next);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = _month == currentMonth();

    final workedMinutes = _records.fold<int>(
      0,
      (sum, record) => sum + (record.workedMinutes ?? 0),
    );
    final lateMinutes = _records.fold<int>(
      0,
      (sum, record) => sum + (record.lateMinutes ?? 0),
    );
    final presentDays = _records
        .where((record) => record.status == 'present' || record.status == 'late')
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Ирцийн түүх')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: Text(
                    monthLabel(_month),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: isCurrentMonth ? null : () => _shift(1),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Ирсэн өдөр',
                    value: '$presentDays',
                    color: AppTheme.success,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: 'Ажилласан',
                    value: formatMinutes(workedMinutes),
                    color: AppTheme.brand,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: 'Хоцорсон',
                    value: formatMinutes(lateMinutes),
                    color: AppTheme.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_loading)
              const LoadingView()
            else if (_error != null)
              ErrorNotice(message: _error!, onRetry: _load)
            else
              SectionCard(
                title: 'Өдрүүд',
                child: _records.isEmpty
                    ? const EmptyState(
                        message: 'Энэ сард бүртгэл байхгүй байна',
                        icon: Icons.event_busy_outlined,
                      )
                    : Column(
                        children: [
                          for (final record in _records)
                            AttendanceRow(
                              record: record,
                              onCorrect: () async {
                                final created =
                                    await Navigator.of(context).push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        CorrectionFormScreen(record: record),
                                  ),
                                );
                                if (created == true) _load();
                              },
                            ),
                        ],
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
