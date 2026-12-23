import 'package:flutter/material.dart';

import '../../models/hr_extras.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';

/// Daily colleague ratings: rate peers, see your own score, reply to feedback.
class PeerReviewScreen extends StatefulWidget {
  const PeerReviewScreen({super.key});

  @override
  State<PeerReviewScreen> createState() => _PeerReviewScreenState();
}

class _PeerReviewScreenState extends State<PeerReviewScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  PeerList? _peers;
  PeerReviewSummary? _summary;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        HrRepository.instance.peers(),
        HrRepository.instance.myPeerReviews(),
      ]);

      if (mounted) {
        setState(() {
          _peers = results[0] as PeerList;
          _summary = results[1] as PeerReviewSummary;
          _loading = false;
          _error = null;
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
          _error = 'Үнэлгээ авахад алдаа гарлаа';
          _loading = false;
        });
      }
    }
  }

  Future<void> _rate(Peer peer) async {
    final draft = await showModalBottomSheet<_RatingDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RatingSheet(peer: peer),
    );
    if (draft == null) return;

    setState(() => _busy = true);
    try {
      await HrRepository.instance.ratePeer(
        subjectEmployeeId: peer.id,
        score: draft.score,
        comment: draft.comment,
      );
      await _load();
      if (mounted) showTopMessage(context, 'Үнэлгээ хадгалагдлаа');
    } on ApiException catch (e) {
      if (mounted) showTopMessage(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        showTopMessage(context, 'Үнэлгээ хадгалахад алдаа гарлаа', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reply(PeerReview review) async {
    final controller = TextEditingController();
    final reply = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Хариу бичих'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Хариу...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Болих'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Илгээх'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reply == null || reply.isEmpty) return;

    try {
      await HrRepository.instance.replyToPeerReview(review.id, reply);
      await _load();
      if (mounted) showTopMessage(context, 'Хариу илгээгдлээ');
    } on ApiException catch (e) {
      if (mounted) showTopMessage(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        showTopMessage(context, 'Хариу илгээхэд алдаа гарлаа', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Хамт ажиллагчийн үнэлгээ'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppTheme.brand,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: AppTheme.brand,
          tabs: const [
            Tab(text: 'Үнэлэх'),
            Tab(text: 'Миний үнэлгээ'),
          ],
        ),
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: ErrorNotice(message: _error!, onRetry: _load),
                )
              : TabBarView(
                  controller: _tabs,
                  children: [_buildRateTab(), _buildMineTab()],
                ),
    );
  }

  Widget _buildRateTab() {
    final peers = _peers?.peers ?? const <Peer>[];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Өнөөдөр (${formatDayLabel(_peers?.reviewDate ?? todayWorkDate())}) '
            'хамт ажиллагчаа үнэлээрэй. Нэг хүнийг өдөрт нэг удаа үнэлнэ.',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),

          if (peers.isEmpty)
            const EmptyState(
              message: 'Үнэлэх хамт ажиллагч байхгүй байна',
              icon: Icons.groups_outlined,
            )
          else
            for (final peer in peers)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: AppTheme.cardDecoration(),
                  child: Row(
                    children: [
                      EmployeeAvatar(
                        photoUrl: peer.photo,
                        initials: peer.initials,
                        size: 40,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              peer.fullName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (peer.positionName.isNotEmpty)
                              Text(
                                peer.positionName,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (peer.reviewedToday)
                        const Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 16,
                              color: AppTheme.success,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Үнэлсэн',
                              style: TextStyle(
                                color: AppTheme.success,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      else
                        TextButton(
                          onPressed: _busy ? null : () => _rate(peer),
                          child: const Text('Үнэлэх'),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildMineTab() {
    final summary = _summary;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.cardDecoration(),
            child: Column(
              children: [
                Text(
                  summary?.averageScore == null
                      ? '—'
                      : summary!.averageScore!.toStringAsFixed(2),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.brand,
                  ),
                ),
                const Text(
                  'Дундаж үнэлгээ (5 онооноос)',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '${summary?.received.length ?? 0} үнэлгээ хүлээн авсан',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          SectionCard(
            title: 'Надад өгсөн үнэлгээ',
            child: (summary?.received.isEmpty ?? true)
                ? const EmptyState(message: 'Үнэлгээ байхгүй байна')
                : Column(
                    children: [
                      for (final review in summary!.received)
                        _ReviewRow(
                          review: review,
                          onReply: review.reply.isEmpty
                              ? () => _reply(review)
                              : null,
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),

          SectionCard(
            title: 'Миний өгсөн үнэлгээ',
            child: (summary?.given.isEmpty ?? true)
                ? const EmptyState(message: 'Үнэлгээ өгөөгүй байна')
                : Column(
                    children: [
                      for (final review in summary!.given)
                        _ReviewRow(review: review, showSubject: true),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.review,
    this.showSubject = false,
    this.onReply,
  });

  final PeerReview review;
  final bool showSubject;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ScoreStars(score: review.score),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  showSubject && review.subjectName.isNotEmpty
                      ? review.subjectName
                      : formatDayLabel(review.reviewDate),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (showSubject)
                Text(
                  formatDayLabel(review.reviewDate),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          if (review.comment.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                review.comment,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          if (review.reply.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 12),
              child: Text(
                'Хариу: ${review.reply}',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          if (onReply != null)
            TextButton(
              onPressed: onReply,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Хариу бичих'),
            ),
        ],
      ),
    );
  }
}

class _ScoreStars extends StatelessWidget {
  const _ScoreStars({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= 5; i += 1)
          Icon(
            i <= score ? Icons.star : Icons.star_border,
            size: 15,
            color: AppTheme.accent,
          ),
      ],
    );
  }
}

class _RatingDraft {
  const _RatingDraft({required this.score, this.comment});
  final int score;
  final String? comment;
}

class _RatingSheet extends StatefulWidget {
  const _RatingSheet({required this.peer});

  final Peer peer;

  @override
  State<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<_RatingSheet> {
  final _comment = TextEditingController();
  int _score = 5;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EmployeeAvatar(
                  photoUrl: widget.peer.photo,
                  initials: widget.peer.initials,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.peer.fullName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i += 1)
                  IconButton(
                    onPressed: () => setState(() => _score = i),
                    icon: Icon(
                      i <= _score ? Icons.star : Icons.star_border,
                      size: 34,
                      color: AppTheme.accent,
                    ),
                  ),
              ],
            ),
            Center(
              child: Text(
                '$_score / 5',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _comment,
              maxLines: 3,
              maxLength: 400,
              decoration: const InputDecoration(
                labelText: 'Санал (заавал биш)',
              ),
            ),
            const SizedBox(height: 8),

            FilledButton(
              onPressed: () => Navigator.of(context).pop(
                _RatingDraft(
                  score: _score,
                  comment: _comment.text.trim().isEmpty
                      ? null
                      : _comment.text.trim(),
                ),
              ),
              child: const Text('Үнэлэх'),
            ),
          ],
        ),
      ),
    );
  }
}
