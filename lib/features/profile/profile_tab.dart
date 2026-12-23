import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/profile.dart';
import '../../screens/change_password_screen.dart';
import '../../services/api_client.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../services/session_store.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';
import '../notes/notes_screen.dart';
import '../notifications/notifications_screen.dart';
import '../peer_review/peer_review_screen.dart';
import 'anket_section_screen.dart';
import 'profile_details_screen.dart';

/// "Бүгд" — the employee's anket: personal data, bank, education, awards,
/// family and emergency contacts.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, required this.onSignedOut});

  final Future<void> Function() onSignedOut;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Profile? _profile;
  bool _loading = true;
  bool _uploading = false;
  String? _error;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _profile = SessionStore.instance.profile;
    _loading = _profile == null;
    _load();
    _loadUnread();
  }

  Future<void> _load() async {
    try {
      final profile = await SessionStore.instance.refresh();
      if (mounted) {
        setState(() {
          _profile = profile;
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
          _error = 'Профайл авахад алдаа гарлаа';
          _loading = false;
        });
      }
    }
  }

  /// Same count the bell on the Ирц screen shows.
  Future<void> _loadUnread() async {
    try {
      final count = await HrRepository.instance.unreadNotificationCount();
      if (mounted) setState(() => _unread = count);
    } catch (_) {
      // A missing badge is not worth surfacing an error for.
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_load(), _loadUnread()]);
  }

  Future<void> _changePhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      await HrRepository.instance.uploadPhoto(picked.path);
      await _load();
      if (mounted) showTopMessage(context, 'Зураг шинэчлэгдлээ');
    } on ApiException catch (e) {
      if (mounted) showTopMessage(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        showTopMessage(context, 'Зураг хуулахад алдаа гарлаа', isError: true);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showSignOutDialog(context);
    if (confirmed != true) return;

    await ApiClient.instance.logout();
    SessionStore.instance.clear();
    await widget.onSignedOut();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _openSection(AnketSectionConfig config) async {
    await _open(AnketSectionScreen(config: config));
    if (mounted) _load();
  }

  Future<void> _openDetails(ProfileDetailsKind kind) async {
    final profile = _profile;
    if (profile == null) return;
    await _open(ProfileDetailsScreen(kind: kind, profile: profile));
    // Details may have been edited; refresh as the old inline Засах did.
    if (mounted) _load();
  }

  Future<void> _openNotifications() async {
    await _open(const NotificationsScreen());
    if (mounted) _loadUnread();
  }

  @override
  Widget build(BuildContext context) {
    return ProfileView(
      profile: _profile,
      loading: _loading,
      error: _error,
      uploading: _uploading,
      unread: _unread,
      onRefresh: _refresh,
      onChangePhoto: _changePhoto,
      onOpenDetails: _openDetails,
      onOpenSection: _openSection,
      onNotifications: _openNotifications,
      onNotes: () => _open(const NotesScreen()),
      onPeerReview: () => _open(const PeerReviewScreen()),
      onChangePassword: () => _open(const ChangePasswordScreen()),
      onSignOut: _signOut,
    );
  }
}

/// "Системээс гарахдаа итгэлтэй байна уу?" — true when Гарах was chosen.
Future<bool?> showSignOutDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.logout_rounded, color: AppTheme.danger),
      title: const Text('Гарах'),
      content: const Text('Системээс гарахдаа итгэлтэй байна уу?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          style: TextButton.styleFrom(foregroundColor: AppTheme.textPrimary),
          child: const Text('Болих'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
          child: const Text('Гарах'),
        ),
      ],
    ),
  );
}

/// The Профайл screen itself. Purely presentational.
class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.profile,
    required this.loading,
    required this.error,
    required this.uploading,
    required this.unread,
    required this.onRefresh,
    required this.onChangePhoto,
    required this.onOpenDetails,
    required this.onOpenSection,
    required this.onNotifications,
    required this.onNotes,
    required this.onPeerReview,
    required this.onChangePassword,
    required this.onSignOut,
  });

  final Profile? profile;
  final bool loading;
  final String? error;
  final bool uploading;
  final int unread;
  final Future<void> Function() onRefresh;
  final VoidCallback onChangePhoto;
  final void Function(ProfileDetailsKind) onOpenDetails;
  final void Function(AnketSectionConfig) onOpenSection;
  final VoidCallback onNotifications;
  final VoidCallback onNotes;
  final VoidCallback onPeerReview;
  final VoidCallback onChangePassword;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final profile = this.profile;

    return Scaffold(
      body: StatusBarScrim(
        child: RefreshIndicator(
          onRefresh: onRefresh,
          edgeOffset: MediaQuery.paddingOf(context).top,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (profile == null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppTheme.gutter,
                    MediaQuery.paddingOf(context).top + 16,
                    AppTheme.gutter,
                    24,
                  ),
                  child: loading
                      ? const LoadingView()
                      : ErrorNotice(
                          message: error ?? 'Профайл авахад алдаа гарлаа',
                          onRetry: onRefresh,
                        ),
                )
              else ...[
                _HeaderWithShortcuts(
                  employee: profile.employee,
                  completion: profile.completion,
                  uploading: uploading,
                  unread: unread,
                  onChangePhoto: onChangePhoto,
                  onNotifications: onNotifications,
                  onNotes: onNotes,
                  onPeerReview: onPeerReview,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.gutter,
                    24,
                    AppTheme.gutter,
                    28,
                  ),
                  child: _Body(
                    profile: profile,
                    onOpenDetails: onOpenDetails,
                    onOpenSection: onOpenSection,
                    onChangePassword: onChangePassword,
                    onSignOut: onSignOut,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// White header (photo, name, anket %) with the shortcut card overlapping
/// its rounded bottom edge.
class _HeaderWithShortcuts extends StatelessWidget {
  const _HeaderWithShortcuts({
    required this.employee,
    required this.completion,
    required this.uploading,
    required this.unread,
    required this.onChangePhoto,
    required this.onNotifications,
    required this.onNotes,
    required this.onPeerReview,
  });

  final Employee employee;
  final Completion completion;
  final bool uploading;
  final int unread;
  final VoidCallback onChangePhoto;
  final VoidCallback onNotifications;
  final VoidCallback onNotes;
  final VoidCallback onPeerReview;

  @override
  Widget build(BuildContext context) {
    final ready = completion.canUseAttendance;
    final subtitle = [
      employee.positionName,
      employee.departmentName,
    ].where((value) => value.isNotEmpty).join(', ');

    return Stack(
      children: [
        // The white panel stops halfway down the shortcut card.
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 44,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppTheme.gutter,
            MediaQuery.paddingOf(context).top + 24,
            AppTheme.gutter,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _AvatarWithRing(
                    employee: employee,
                    percent: completion.percent,
                    ready: ready,
                    uploading: uploading,
                    onChangePhoto: onChangePhoto,
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          employee.fullName,
                          style: const TextStyle(
                            fontSize: 22,
                            height: 28 / 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: AppTheme.titleTracking,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 20 / 15,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          'Анкет ${completion.percent}% бүрдсэн',
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight.w700,
                            color: ready ? AppTheme.brand : AppTheme.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _Shortcuts(
                unread: unread,
                onNotifications: onNotifications,
                onNotes: onNotes,
                onPeerReview: onPeerReview,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Photo inside the anket-completion ring, with the camera button.
class _AvatarWithRing extends StatelessWidget {
  const _AvatarWithRing({
    required this.employee,
    required this.percent,
    required this.ready,
    required this.uploading,
    required this.onChangePhoto,
  });

  final Employee employee;
  final int percent;
  final bool ready;
  final bool uploading;
  final VoidCallback onChangePhoto;

  static const double size = 92;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 8,
      height: size + 8,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: size,
            height: size,
            child: Semantics(
              label: 'Анкет $percent% бүрдсэн',
              child: CustomPaint(
                painter: _CompletionRingPainter(
                  progress: percent / 100,
                  color: ready ? AppTheme.brand : AppTheme.warningStrong,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: EmployeeAvatar(
                    photoUrl: employee.photo,
                    initials: employee.initials,
                    size: size - 18,
                  ),
                ),
              ),
            ),
          ),
          // 48×48 tap target around the 32 px camera button.
          Positioned(
            right: -14,
            bottom: -14,
            width: 48,
            height: 48,
            child: Tooltip(
              message: 'Зураг солих',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: uploading ? null : onChangePhoto,
                child: Center(
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.brand,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.surface, width: 2),
                    ),
                    child: uploading
                        ? const BrandSpinner(
                            size: 14,
                            color: AppTheme.onBrand,
                            trackColor: Colors.transparent,
                          )
                        : const Icon(
                            Icons.photo_camera_outlined,
                            size: 16,
                            color: AppTheme.onBrand,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionRingPainter extends CustomPainter {
  const _CompletionRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      arcRect,
      0,
      math.pi * 2,
      false,
      paint..color = AppTheme.ringTrack,
    );
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    if (sweep > 0) {
      canvas.drawArc(arcRect, -math.pi / 2, sweep, false, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_CompletionRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({
    required this.unread,
    required this.onNotifications,
    required this.onNotes,
    required this.onPeerReview,
  });

  final int unread;
  final VoidCallback onNotifications;
  final VoidCallback onNotes;
  final VoidCallback onPeerReview;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        // Soft on all sides, so the card stands off the white header too.
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withValues(alpha: 0.07),
            blurRadius: 20,
          ),
          BoxShadow(
            color: AppTheme.textPrimary.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Shortcut(
              icon: UnreadBadge(
                count: unread,
                child: const Icon(Icons.notifications_none_rounded),
              ),
              label: 'Мэдэгдэл',
              semanticsLabel: unread > 0
                  ? 'Мэдэгдэл, $unread шинэ'
                  : 'Мэдэгдэл',
              onTap: onNotifications,
            ),
            _Shortcut(
              icon: const Icon(Icons.sticky_note_2_outlined),
              label: 'Тэмдэглэл',
              semanticsLabel: 'Миний тэмдэглэл',
              onTap: onNotes,
            ),
            _Shortcut(
              icon: const Icon(Icons.star_outline_rounded),
              label: 'Үнэлгээ',
              semanticsLabel: 'Хамт ажиллагчийн үнэлгээ',
              onTap: onPeerReview,
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: semanticsLabel,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme(
                  data: const IconThemeData(color: AppTheme.brand, size: 26),
                  child: icon,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.profile,
    required this.onOpenDetails,
    required this.onOpenSection,
    required this.onChangePassword,
    required this.onSignOut,
  });

  final Profile profile;
  final void Function(ProfileDetailsKind) onOpenDetails;
  final void Function(AnketSectionConfig) onOpenSection;
  final VoidCallback onChangePassword;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final completion = profile.completion;
    final employee = profile.employee;
    final showNotice =
        !completion.canUseAttendance || !completion.hasValidBankAccount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showNotice) ...[
          NoticePanel(
            tone: NoticeTone.warning,
            icon: Icons.error_outline_rounded,
            title: completion.canUseAttendance
                ? null
                : completion.missing.isEmpty
                ? 'Анкетаа бүрэн болгосны дараа ирц бүртгэх боломжтой '
                      'болно.'
                : 'Дутуу: ${completion.missing.join(', ')}',
            lines: [
              if (!completion.hasValidBankAccount)
                'Цалин олгоход дансны мэдээлэл бүрэн байх шаардлагатай.',
            ],
          ),
          const SizedBox(height: 26),
        ],
        const SectionHeader(title: 'Миний анкет'),
        const SizedBox(height: 4),
        NavRow(
          title: 'Хувийн мэдээлэл',
          onTap: () => onOpenDetails(ProfileDetailsKind.personal),
        ),
        NavRow(
          title: 'Ажлын мэдээлэл',
          value: employee.code,
          onTap: () => onOpenDetails(ProfileDetailsKind.work),
        ),
        NavRow(
          title: 'Банкны мэдээлэл',
          value: completion.hasValidBankAccount
              ? maskAccountNumber(employee.bankAccountNumber)
              : 'Дутуу',
          warn: !completion.hasValidBankAccount,
          onTap: () => onOpenDetails(ProfileDetailsKind.bank),
        ),
        for (final config in anketSections(profile))
          NavRow(
            title: config.title,
            value: config.entries.isEmpty
                ? 'Байхгүй'
                : '${config.entries.length} бүртгэл',
            warn: config.required && config.entries.isEmpty,
            onTap: () => onOpenSection(config),
          ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onChangePassword,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.fill,
                  foregroundColor: AppTheme.brand,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  textStyle: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
                child: const Text('Нууц үг солих', textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: onSignOut,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.danger,
                ),
                child: const Text('Гарах', textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
