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
    return PeerReviewView(
      tabs: _tabs,
      peers: _peers,
      summary: _summary,
      loading: _loading,
      busy: _busy,
      error: _error,
      onRefresh: _load,
      onRate: _rate,
      onReply: _reply,
    );
  }
}

/// The peer review screen itself: segmented tabs (swipe still works) over
/// "Үнэлэх" and "Миний үнэлгээ". Purely presentational.
class PeerReviewView extends StatelessWidget {
  const PeerReviewView({
    super.key,
    required this.tabs,
    required this.peers,
    required this.summary,
    required this.loading,
    required this.busy,
    required this.error,
    required this.onRefresh,
    required this.onRate,
    required this.onReply,
  });

  final TabController tabs;
  final PeerList? peers;
  final PeerReviewSummary? summary;
  final bool loading;
  final bool busy;
  final String? error;
  final Future<void> Function() onRefresh;
  final void Function(Peer) onRate;
  final void Function(PeerReview) onReply;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppBarTitle('Хамт ажиллагчийн үнэлгээ')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.gutter,
              4,
              AppTheme.gutter,
              0,
            ),
            child: SegmentedTabs(
              controller: tabs,
              labels: const ['Үнэлэх', 'Миний үнэлгээ'],
            ),
          ),
          Expanded(
            child: loading
                ? const LoadingView()
                : error != null
                    ? Padding(
                        padding: const EdgeInsets.all(AppTheme.gutter),
                        child: ErrorNotice(message: error!, onRetry: onRefresh),
                      )
                    : TabBarView(
                        controller: tabs,
                        children: [
                          _buildRateTab(context),
                          _buildMineTab(context),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  EdgeInsets _listPadding(BuildContext context) => EdgeInsets.fromLTRB(
        AppTheme.gutter,
        20,
        AppTheme.gutter,
        24 + MediaQuery.paddingOf(context).bottom,
      );

  Widget _buildRateTab(BuildContext context) {
    final list = peers?.peers ?? const <Peer>[];

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _listPadding(context),
        children: [
          Text(
            'Өнөөдөр (${formatDayLabel(peers?.reviewDate ?? todayWorkDate())}) '
            'хамт ажиллагчаа үнэлээрэй. Нэг хүнийг өдөрт нэг удаа үнэлнэ.',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 15,
              height: 22 / 15,
            ),
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const EmptyState(
              message: 'Үнэлэх хамт ажиллагч байхгүй байна',
              icon: Icons.groups_outlined,
            )
          else
            for (final peer in list)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppTheme.border)),
                ),
                child: Row(
                  children: [
                    EmployeeAvatar(
                      photoUrl: peer.photo,
                      initials: peer.initials,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            peer.fullName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (peer.positionName.isNotEmpty)
                            Text(
                              peer.positionName,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 14,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (peer.reviewedToday)
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: AppTheme.success,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Үнэлсэн',
                            style: TextStyle(
                              color: AppTheme.success,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      )
                    else
                      OutlinedButton(
                        onPressed: busy ? null : () => onRate(peer),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(88, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusInput,
                            ),
                          ),
                        ),
                        child: const Text('Үнэлэх'),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildMineTab(BuildContext context) {
    final summary = this.summary;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _listPadding(context),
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
                    fontSize: 44,
                    height: 48 / 44,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    color: AppTheme.brand,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Дундаж үнэлгээ (5 онооноос)',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${summary?.received.length ?? 0} үнэлгээ хүлээн авсан',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          const SectionHeader(title: 'Надад өгсөн үнэлгээ'),
          if (summary?.received.isEmpty ?? true)
            const EmptyState(message: 'Үнэлгээ байхгүй байна')
          else
            for (final review in summary!.received)
              _ReviewRow(
                review: review,
                onReply: review.reply.isEmpty ? () => onReply(review) : null,
              ),
          const SizedBox(height: 26),
          const SectionHeader(title: 'Миний өгсөн үнэлгээ'),
          if (summary?.given.isEmpty ?? true)
            const EmptyState(message: 'Үнэлгээ өгөөгүй байна')
          else
            for (final review in summary!.given)
              _ReviewRow(review: review, showSubject: true),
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ScoreStars(score: review.score),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  showSubject && review.subjectName.isNotEmpty
                      ? review.subjectName
                      : formatDayLabel(review.reviewDate),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
              ),
              if (showSubject)
                Text(
                  formatDayLabel(review.reviewDate),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 13,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
            ],
          ),
          if (review.comment.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                review.comment,
                style: const TextStyle(fontSize: 15, height: 22 / 15),
              ),
            ),
          if (review.reply.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: BoxDecoration(
                color: AppTheme.fill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Хариу: ${review.reply}',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          if (onReply != null)
            TextButton.icon(
              onPressed: onReply,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: AlignmentDirectional.centerStart,
              ),
              icon: const Icon(Icons.reply_rounded, size: 18),
              label: const Text('Хариу бичих'),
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
    return Semantics(
      container: true,
      label: '$score / 5',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i += 1)
            Icon(
              i <= score ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 18,
              color: AppTheme.brand,
            ),
        ],
      ),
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
        left: AppTheme.gutter,
        right: AppTheme.gutter,
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.paddingOf(context).bottom +
            16,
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
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.peer.fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i += 1)
                  IconButton(
                    tooltip: '$i / 5',
                    onPressed: () => setState(() => _score = i),
                    icon: Icon(
                      i <= _score
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 36,
                      color: AppTheme.brand,
                    ),
                  ),
              ],
            ),
            Center(
              child: Text(
                '$_score / 5',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabular,
                ),
              ),
            ),
            const SizedBox(height: 16),

            LabeledField(
              label: 'Санал (заавал биш)',
              child: TextField(
                controller: _comment,
                maxLines: 3,
                maxLength: 400,
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 8),

            PrimaryButton(
              label: 'Үнэлэх',
              onPressed: () => Navigator.of(context).pop(
                _RatingDraft(
                  score: _score,
                  comment: _comment.text.trim().isEmpty
                      ? null
                      : _comment.text.trim(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The rating sheet, for previews. The screen opens the same sheet itself.
class RatingSheet extends StatelessWidget {
  const RatingSheet({super.key, required this.peer});

  final Peer peer;

  @override
  Widget build(BuildContext context) => _RatingSheet(peer: peer);
}
