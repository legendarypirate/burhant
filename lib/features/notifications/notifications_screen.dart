import 'package:flutter/material.dart';

import '../../models/hr_extras.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';

/// In-app inbox: leave/correction decisions, peer reviews, announcements.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

const Map<String, IconData> _typeIcons = {
  'leave_reviewed': Icons.event_available_outlined,
  'correction_reviewed': Icons.edit_calendar_outlined,
  'attendance_adjusted': Icons.access_time_outlined,
  'peer_review_received': Icons.star_outline,
  'announcement': Icons.campaign_outlined,
};

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await HrRepository.instance.notifications();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });

      // Opening the inbox counts as reading it.
      if (items.any((item) => item.isUnread)) {
        await HrRepository.instance.markNotificationsRead();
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
          _error = 'Мэдэгдэл авахад алдаа гарлаа';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationsView(
      items: _items,
      loading: _loading,
      error: _error,
      onRefresh: _load,
    );
  }
}

/// The Мэдэгдэл inbox itself. Purely presentational.
class NotificationsView extends StatelessWidget {
  const NotificationsView({
    super.key,
    required this.items,
    required this.loading,
    required this.error,
    required this.onRefresh,
  });

  final List<AppNotification> items;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppBarTitle('Мэдэгдэл')),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppTheme.gutter,
            4,
            AppTheme.gutter,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            if (loading)
              const LoadingView()
            else if (error != null)
              ErrorNotice(message: error!, onRetry: onRefresh)
            else if (items.isEmpty)
              const EmptyState(
                message: 'Мэдэгдэл байхгүй байна',
                icon: Icons.notifications_none,
              )
            else
              for (final item in items) _NotificationRow(item: item),
          ],
        ),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.item});

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.brandTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _typeIcons[item.type] ?? Icons.info_outline,
              size: 20,
              color: AppTheme.brand,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight:
                        item.isUnread ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                if (item.body.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      item.body,
                      style: const TextStyle(fontSize: 15, height: 22 / 15),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Text(
                        formatDateTime(item.createdAt),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          fontFeatures: AppTheme.tabular,
                        ),
                      ),
                      // Unread is a dot plus a word, never the dot alone.
                      if (item.isUnread) ...[
                        const SizedBox(width: 10),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.brand,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'Шинэ',
                          style: TextStyle(
                            color: AppTheme.brand,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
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

/// App-bar bell that shows the unread badge and opens the inbox.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final count = await HrRepository.instance.unreadNotificationCount();
      if (mounted) setState(() => _unread = count);
    } catch (_) {
      // A missing badge is not worth surfacing an error for.
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _unread > 0 ? 'Мэдэгдэл, $_unread шинэ' : 'Мэдэгдэл',
      onPressed: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        );
        _refresh();
      },
      icon: UnreadBadge(
        count: _unread,
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}
