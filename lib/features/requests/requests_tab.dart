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

class _RequestsTabState extends State<RequestsTab> {
  List<LeaveRequest> _leaves = const [];
  List<CorrectionRequest> _corrections = const [];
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

  Future<void> _openForm(int tab) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            tab == 0 ? const LeaveFormScreen() : const CorrectionFormScreen(),
      ),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return RequestsView(
      leaves: _leaves,
      corrections: _corrections,
      loading: _loading,
      error: _error,
      onRefresh: _load,
      onCreate: _openForm,
    );
  }
}

/// The Хүсэлт screen itself: title, segmented tabs (swipe still works), the
/// two lists and one full-width button that opens the matching form.
class RequestsView extends StatefulWidget {
  const RequestsView({
    super.key,
    required this.leaves,
    required this.corrections,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onCreate,
    this.initialTab = 0,
  });

  final List<LeaveRequest> leaves;
  final List<CorrectionRequest> corrections;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;

  /// Called with the current tab: 0 = leave, 1 = correction.
  final void Function(int tab) onCreate;
  final int initialTab;

  @override
  State<RequestsView> createState() => _RequestsViewState();
}

class _RequestsViewState extends State<RequestsView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.initialTab,
  );

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leaveTab = _tabs.index == 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppTheme.gutter,
                20,
                AppTheme.gutter,
                16,
              ),
              child: Text(
                'Хүсэлт',
                style: TextStyle(
                  fontSize: 28,
                  height: 34 / 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: AppTheme.titleTracking,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
              child: SegmentedTabs(
                controller: _tabs,
                labels: const ['Чөлөө', 'Цаг залруулга'],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: widget.onRefresh,
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    _RequestList(
                      loading: widget.loading,
                      error: widget.error,
                      onRetry: widget.onRefresh,
                      empty: 'Чөлөөний хүсэлт байхгүй байна',
                      items: widget.leaves.map(_leaveItem).toList(),
                    ),
                    _RequestList(
                      loading: widget.loading,
                      error: widget.error,
                      onRetry: widget.onRefresh,
                      empty: 'Залруулгын хүсэлт байхгүй байна',
                      items: widget.corrections.map(_correctionItem).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          icon: Icons.add_rounded,
          label: leaveTab ? 'Чөлөө хүсэх' : 'Цаг залруулах',
          onPressed: () => widget.onCreate(_tabs.index),
        ),
      ),
    );
  }

  _RequestItem _leaveItem(LeaveRequest request) {
    final single = request.startDate == request.endDate;
    return _RequestItem(
      status: request.status,
      date: single
          ? formatDayLabel(request.startDate)
          : '${formatDayLabel(request.startDate)} – '
                '${formatDayLabel(request.endDate)}',
      dateEnd: single ? null : '– ${formatDayLabel(request.endDate)}',
      dateStart: formatDayLabel(request.startDate),
      title: '${request.typeLabel}, ${formatHours(request.totalHours)}',
      detail: request.reason,
      reviewNote: request.reviewNote,
      createdAt: request.createdAt,
    );
  }

  _RequestItem _correctionItem(CorrectionRequest request) {
    final times = [
      if (request.requestedCheckInAt != null)
        formatTime(request.requestedCheckInAt),
      if (request.requestedCheckOutAt != null)
        formatTime(request.requestedCheckOutAt),
    ].join(' – ');
    final pending = request.status == 'pending';

    return _RequestItem(
      status: request.status,
      date: formatDayLabel(request.workDate),
      dateStart: formatDayLabel(request.workDate),
      // Pending card: "Явсан цаг 18:05" / reason.
      // Decided row:  "Ирсэн цаг" / "08:56, reason".
      title: pending && times.isNotEmpty
          ? '${request.typeLabel} $times'
          : request.typeLabel,
      detail: pending || times.isEmpty
          ? request.reason
          : [times, request.reason].where((v) => v.isNotEmpty).join(', '),
      reviewNote: request.reviewNote,
      createdAt: request.createdAt,
    );
  }
}

/// What one request shows, whichever kind it is.
class _RequestItem {
  const _RequestItem({
    required this.status,
    required this.date,
    required this.dateStart,
    required this.title,
    required this.detail,
    required this.reviewNote,
    required this.createdAt,
    this.dateEnd,
  });

  final String status;

  /// Full date or range, for the pending card ("12/28 – 12/29").
  final String date;

  /// First line of the date column in decided rows, and the optional second.
  final String dateStart;
  final String? dateEnd;
  final String title;
  final String detail;
  final String reviewNote;
  final DateTime? createdAt;

  bool get pending => status == 'pending';
}

class _RequestList extends StatelessWidget {
  const _RequestList({
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.empty,
    required this.items,
  });

  final bool loading;
  final String? error;
  final Future<void> Function() onRetry;
  final String empty;
  final List<_RequestItem> items;

  @override
  Widget build(BuildContext context) {
    final pending = items.where((item) => item.pending).toList();
    final decided = items.where((item) => !item.pending).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppTheme.gutter,
        20,
        AppTheme.gutter,
        24,
      ),
      children: [
        if (loading)
          const LoadingView()
        else if (error != null)
          ErrorNotice(message: error!, onRetry: onRetry)
        else if (items.isEmpty)
          EmptyState(message: empty, icon: Icons.description_outlined)
        else ...[
          for (final item in pending) ...[
            _PendingCard(item: item),
            const SizedBox(height: 14),
          ],
          if (decided.isNotEmpty) ...[
            if (pending.isNotEmpty) const SizedBox(height: 12),
            const SectionHeader(title: 'Шийдвэрлэсэн'),
            const SizedBox(height: 4),
            for (final item in decided) _DecidedRow(item: item),
          ],
        ],
      ],
    );
  }
}

String _sentLabel(DateTime? createdAt) =>
    'Илгээсэн: ${formatDateTime(createdAt)}';

const _sentStyle = TextStyle(
  color: AppTheme.textMuted,
  fontSize: 13,
  height: 18 / 13,
  fontFeatures: AppTheme.tabular,
);

/// A request still waiting for HR: white card with a warning strip on top.
class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.item});

  final _RequestItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppTheme.warningTint,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Row(
              children: [
                Icon(
                  statusIconOf(reviewStyleOf(item.status)),
                  size: 20,
                  color: AppTheme.warningOnTint,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reviewStyleOf(item.status).label,
                    style: const TextStyle(
                      color: AppTheme.warningOnTint,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    item.date,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 28,
                      height: 34 / 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: AppTheme.titleTracking,
                      fontFeatures: AppTheme.tabular,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (item.detail.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.detail,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 22 / 15,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
                if (item.reviewNote.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _ReviewNote(status: item.status, note: item.reviewNote),
                ],
                if (item.createdAt != null) ...[
                  const SizedBox(height: 10),
                  Text(_sentLabel(item.createdAt), style: _sentStyle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// An approved or rejected request: flat row with a divider.
class _DecidedRow extends StatelessWidget {
  const _DecidedRow({required this.item});

  final _RequestItem item;

  @override
  Widget build(BuildContext context) {
    final dateWidth = MediaQuery.textScalerOf(context).scale(56);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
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
                  item.dateStart,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
                if (item.dateEnd != null)
                  Text(
                    item.dateEnd!,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 18 / 14,
                      color: AppTheme.textMuted,
                      fontFeatures: AppTheme.tabular,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip(style: reviewStyleOf(item.status), dense: true),
                  ],
                ),
                if (item.detail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.detail,
                    style: const TextStyle(fontSize: 15, height: 22 / 15),
                  ),
                ],
                if (item.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(_sentLabel(item.createdAt), style: _sentStyle),
                ],
                if (item.reviewNote.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _ReviewNote(status: item.status, note: item.reviewNote),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Шийдвэрийн тайлбар" in a panel tinted by the decision.
class _ReviewNote extends StatelessWidget {
  const _ReviewNote({required this.status, required this.note});

  final String status;
  final String note;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      'rejected' => (AppTheme.dangerTint, AppTheme.dangerOnTint),
      'approved' => (AppTheme.successTint, AppTheme.success),
      _ => (AppTheme.warningTint, AppTheme.warningOnTint),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Шийдвэрийн тайлбар',
            style: TextStyle(color: foreground, fontSize: 13, height: 18 / 13),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            style: TextStyle(
              color: foreground,
              fontSize: 15,
              height: 22 / 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
