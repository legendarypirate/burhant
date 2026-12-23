import 'package:burhant/features/attendance/attendance_history_screen.dart';
import 'package:burhant/features/notes/notes_screen.dart';
import 'package:burhant/features/notifications/notifications_screen.dart';
import 'package:burhant/features/peer_review/peer_review_screen.dart';
import 'package:burhant/features/profile/anket_section_screen.dart';
import 'package:burhant/models/attendance.dart';
import 'package:burhant/models/hr_extras.dart';
import 'package:flutter/material.dart';

import 'attendance_fixtures.dart';
import 'profile_fixtures.dart';

/// Fake data for the remaining screens. Nothing here talks to an API.

Widget historyScreen({
  List<AttendanceRecord>? records,
  bool loading = false,
  String? error,
  void Function(int)? onShift,
}) => AttendanceHistoryView(
  month: '2026-12',
  records: records ?? recentDays,
  loading: loading,
  error: error,
  onRefresh: () async {},
  onShift: onShift ?? (_) {},
  onCorrect: (_) {},
);

final notifications = [
  AppNotification(
    id: 1,
    type: 'leave_reviewed',
    title: 'Чөлөөний хүсэлт зөвшөөрөгдлөө',
    body: '12/28 – 12/29, цалинтай чөлөө',
    readAt: null,
    createdAt: ub(11, 20, '2026-12-23'),
  ),
  AppNotification(
    id: 2,
    type: 'correction_reviewed',
    title: 'Цаг залруулга татгалзсан',
    body: 'Баталгаажуулах боломжгүй',
    readAt: ub(9, 0, '2026-12-05'),
    createdAt: ub(16, 2, '2026-12-04'),
  ),
  AppNotification(
    id: 3,
    type: 'announcement',
    title: 'Шинэ жилийн амралт',
    body: '12/31-нд ажил 15:00 цагт тарна.',
    readAt: ub(9, 0, '2026-12-02'),
    createdAt: ub(10, 0, '2026-12-01'),
  ),
];

Widget notificationsScreen({
  List<AppNotification>? items,
  bool loading = false,
  String? error,
}) => NotificationsView(
  items: items ?? notifications,
  loading: loading,
  error: error,
  onRefresh: () async {},
);

final notes = [
  PersonalNote(
    id: 1,
    title: 'Агуулахын тооллого',
    body: 'Хөлдөөгчийн үлдэгдлийг шалгах',
    dueDate: '2026-12-20',
    isDone: false,
    createdAt: ub(9, 0, '2026-12-15'),
  ),
  PersonalNote(
    id: 2,
    title: 'Эрүүл мэндийн үзлэг',
    body: '',
    dueDate: '2026-12-28',
    isDone: false,
    createdAt: ub(9, 0, '2026-12-16'),
  ),
  PersonalNote(
    id: 3,
    title: 'Хувцасны хэмжээ өгөх',
    body: '',
    dueDate: null,
    isDone: true,
    createdAt: ub(9, 0, '2026-12-10'),
  ),
];

Widget notesScreen({
  List<PersonalNote>? list,
  bool loading = false,
  String? error,
  void Function(String)? onTap,
}) => NotesView(
  notes: list ?? notes,
  loading: loading,
  busy: false,
  error: error,
  today: workDate,
  onRefresh: () async {},
  onAdd: () => onTap?.call('add'),
  onToggle: (note) => onTap?.call('toggle ${note.id}'),
  onDelete: (note) => onTap?.call('delete ${note.id}'),
);

const peers = PeerList(
  reviewDate: workDate,
  peers: [
    Peer(
      id: 2,
      fullName: 'Сүх Болд',
      photo: '',
      positionName: 'Жолооч',
      reviewedToday: false,
    ),
    Peer(
      id: 3,
      fullName: 'Ганбаатар Саруул',
      photo: '',
      positionName: 'Мах ангилагч',
      reviewedToday: true,
    ),
  ],
);

const peerSummary = PeerReviewSummary(
  averageScore: 4.25,
  received: [
    PeerReview(
      id: 1,
      reviewDate: '2026-12-22',
      score: 5,
      comment: 'Цагтаа ирж, тусархуу байсан.',
      reply: '',
      subjectName: '',
    ),
    PeerReview(
      id: 2,
      reviewDate: '2026-12-18',
      score: 4,
      comment: 'Ачааг хурдан буулгасан.',
      reply: 'Баярлалаа!',
      subjectName: '',
    ),
  ],
  given: [
    PeerReview(
      id: 3,
      reviewDate: '2026-12-22',
      score: 4,
      comment: '',
      reply: '',
      subjectName: 'Ганбаатар Саруул',
    ),
  ],
);

/// Hosts [PeerReviewView] with its own TabController, as the screen does.
class PeerReviewHost extends StatefulWidget {
  const PeerReviewHost({
    super.key,
    this.initialTab = 0,
    this.loading = false,
    this.error,
    this.onRate,
    this.onReply,
  });

  final int initialTab;
  final bool loading;
  final String? error;
  final void Function(Peer)? onRate;
  final void Function(PeerReview)? onReply;

  @override
  State<PeerReviewHost> createState() => _PeerReviewHostState();
}

class _PeerReviewHostState extends State<PeerReviewHost>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.initialTab,
  );

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PeerReviewView(
    tabs: _tabs,
    peers: peers,
    summary: peerSummary,
    loading: widget.loading,
    busy: false,
    error: widget.error,
    onRefresh: () async {},
    onRate: widget.onRate ?? (_) {},
    onReply: widget.onReply ?? (_) {},
  );
}

/// The Боловсрол section of the incomplete profile (no rows yet) and of the
/// complete one (one row).
AnketSectionConfig educationSection({bool empty = false}) => anketSections(
  empty ? incompleteProfile : completeProfile,
).firstWhere((section) => section.path == 'schools');

AnketSectionConfig familySection() => anketSections(
  completeProfile,
).firstWhere((section) => section.path == 'families');
