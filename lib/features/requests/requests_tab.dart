import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';
import 'correction_form_screen.dart';
import 'leave_form_screen.dart';

/// "Чөлөөний хүсэлт" and "Цаг залруулах" in one place.
class RequestsTab extends StatefulWidget {
  const RequestsTab({super.key});

  @override
  State<RequestsTab> createState() => _RequestsTabState();
}

class _RequestsTabState extends State<RequestsTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  List<LeaveRequest> _leaves = const [];
  List<CorrectionRequest> _corrections = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        HrRepository.instance.leaveRequests(),
        HrRepository.instance.corrections(),
      ]);

      if (mounted) {
        setState(() {
          _leaves = results[0] as List<LeaveRequest>;
          _corrections = results[1] as List<CorrectionRequest>;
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
          _error = 'Хүсэлтүүдийг авахад алдаа гарлаа';
          _loading = false;
        });
      }
    }
  }

  Future<void> _openForm() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _tabs.index == 0
            ? const LeaveFormScreen()
            : const CorrectionFormScreen(),
      ),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Хүсэлт'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppTheme.brand,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: AppTheme.brand,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: const [
            Tab(text: 'Чөлөө'),
            Tab(text: 'Цаг залруулга'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        backgroundColor: AppTheme.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(_tabs.index == 0 ? 'Чөлөө хүсэх' : 'Цаг залруулах'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: TabBarView(
          controller: _tabs,
          children: [
            _buildList(
              empty: 'Чөлөөний хүсэлт байхгүй байна',
              children: _leaves.map(_leaveCard).toList(),
            ),
            _buildList(
              empty: 'Залруулгын хүсэлт байхгүй байна',
              children: _corrections.map(_correctionCard).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList({required String empty, required List<Widget> children}) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (_loading)
          const LoadingView()
        else if (_error != null)
          ErrorNotice(message: _error!, onRetry: _load)
        else if (children.isEmpty)
          EmptyState(message: empty, icon: Icons.assignment_outlined)
        else
          for (final child in children)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: child,
            ),
      ],
    );
  }

  Widget _leaveCard(LeaveRequest request) {
    return _RequestCard(
      title: request.typeLabel,
      status: reviewStyleOf(request.status),
      lines: [
        _CardLine(
          'Хугацаа',
          request.startDate == request.endDate
              ? formatDayLabel(request.startDate)
              : '${formatDayLabel(request.startDate)} – ${formatDayLabel(request.endDate)}',
        ),
        _CardLine('Цаг', formatHours(request.totalHours)),
        _CardLine('Шалтгаан', request.reason),
        if (request.reviewNote.isNotEmpty)
          _CardLine('Шийдвэрийн тайлбар', request.reviewNote),
      ],
      createdAt: request.createdAt,
    );
  }

  Widget _correctionCard(CorrectionRequest request) {
    return _RequestCard(
      title: request.typeLabel,
      status: reviewStyleOf(request.status),
      lines: [
        _CardLine('Огноо', formatDayLabel(request.workDate)),
        if (request.requestedCheckInAt != null)
          _CardLine('Ирсэн цаг', formatTime(request.requestedCheckInAt)),
        if (request.requestedCheckOutAt != null)
          _CardLine('Явсан цаг', formatTime(request.requestedCheckOutAt)),
        _CardLine('Шалтгаан', request.reason),
        if (request.reviewNote.isNotEmpty)
          _CardLine('Шийдвэрийн тайлбар', request.reviewNote),
      ],
      createdAt: request.createdAt,
    );
  }
}

class _CardLine {
  const _CardLine(this.label, this.value);
  final String label;
  final String value;
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.title,
    required this.status,
    required this.lines,
    required this.createdAt,
  });

  final String title;
  final StatusStyle status;
  final List<_CardLine> lines;
  final DateTime? createdAt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusChip(style: status),
            ],
          ),
          const SizedBox(height: 12),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(
                      line.label,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      line.value.isEmpty ? '—' : line.value,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          if (createdAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Илгээсэн: ${formatDateTime(createdAt)}',
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
