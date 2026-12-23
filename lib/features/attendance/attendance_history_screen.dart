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
    return AttendanceHistoryView(
      month: _month,
      records: _records,
      loading: _loading,
      error: _error,
      onRefresh: _load,
      onShift: _shift,
      onCorrect: (record) async {
        final created = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => CorrectionFormScreen(record: record),
          ),
        );
        if (created == true) _load();
      },
    );
  }
}

/// Ирцийн түүх itself: month switcher, totals and days. Presentational.
class AttendanceHistoryView extends StatelessWidget {
  const AttendanceHistoryView({
    super.key,
    required this.month,
    required this.records,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onShift,
    required this.onCorrect,
  });

  final String month;
  final List<AttendanceRecord> records;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;
  final void Function(int delta) onShift;
  final void Function(AttendanceRecord) onCorrect;

  @override
  Widget build(BuildContext context) {
    final isCurrentMonth = month == currentMonth();

    final workedMinutes = records.fold<int>(
      0,
      (sum, record) => sum + (record.workedMinutes ?? 0),
    );
    final lateMinutes = records.fold<int>(
      0,
      (sum, record) => sum + (record.lateMinutes ?? 0),
    );
    final presentDays = records
        .where((record) => record.status == 'present' || record.status == 'late')
        .length;

    return Scaffold(
      appBar: AppBar(title: const AppBarTitle('Ирцийн түүх')),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppTheme.gutter,
            8,
            AppTheme.gutter,
            28 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Өмнөх сар',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => onShift(-1),
                ),
                Expanded(
                  child: Text(
                    monthLabel(month),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Дараах сар',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: isCurrentMonth ? null : () => onShift(1),
                ),
              ],
            ),
            const SizedBox(height: 12),

            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _StatTile(
                      label: 'Ирсэн өдөр',
                      value: '$presentDays',
                      color: AppTheme.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: 'Ажилласан',
                      value: formatMinutes(workedMinutes),
                      color: AppTheme.brand,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: 'Хоцорсон',
                      value: formatMinutes(lateMinutes),
                      color: AppTheme.warning,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),

            if (loading)
              const LoadingView()
            else if (error != null)
              ErrorNotice(message: error!, onRetry: onRefresh)
            else ...[
              const SectionHeader(title: 'Өдрүүд'),
              if (records.isEmpty)
                const EmptyState(
                  message: 'Энэ сард бүртгэл байхгүй байна',
                  icon: Icons.event_busy_outlined,
                )
              else
                for (final record in records)
                  AttendanceRow(
                    record: record,
                    onCorrect: () => onCorrect(record),
                  ),
            ],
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
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabular,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
