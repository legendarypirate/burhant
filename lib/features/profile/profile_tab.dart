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
import 'profile_edit_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _profile = SessionStore.instance.profile;
    _loading = _profile == null;
    _load();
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Гарах'),
        content: const Text('Системээс гарахдаа итгэлтэй байна уу?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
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
    if (confirmed != true) return;

    await ApiClient.instance.logout();
    SessionStore.instance.clear();
    await widget.onSignedOut();
  }

  Future<void> _openSection(AnketSectionConfig config) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AnketSectionScreen(config: config)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Профайл'),
        actions: [
          IconButton(
            tooltip: 'Гарах',
            icon: const Icon(Icons.logout, color: AppTheme.danger),
            onPressed: _signOut,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading && profile == null)
              const LoadingView()
            else if (_error != null && profile == null)
              ErrorNotice(message: _error!, onRetry: _load)
            else if (profile != null) ...[
              _ProfileHeader(
                employee: profile.employee,
                completion: profile.completion,
                uploading: _uploading,
                onChangePhoto: _changePhoto,
              ),
              const SizedBox(height: 16),

              SectionCard(
                title: 'Хувийн мэдээлэл',
                trailing: TextButton(
                  onPressed: () async {
                    final saved = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => ProfileEditScreen(profile: profile),
                      ),
                    );
                    if (saved == true) _load();
                  },
                  child: const Text('Засах'),
                ),
                child: Column(
                  children: [
                    InfoRow(label: 'Овог', value: profile.employee.lastName),
                    const Divider(height: 1),
                    InfoRow(label: 'Нэр', value: profile.employee.firstName),
                    const Divider(height: 1),
                    InfoRow(
                      label: 'Регистр',
                      value: profile.employee.registerNo,
                    ),
                    const Divider(height: 1),
                    InfoRow(label: 'Утас', value: profile.employee.phone),
                    const Divider(height: 1),
                    InfoRow(label: 'И-мэйл', value: profile.employee.email),
                    const Divider(height: 1),
                    InfoRow(
                      label: 'Хүйс',
                      value: const {
                            'male': 'Эрэгтэй',
                            'female': 'Эмэгтэй',
                          }[profile.employee.gender] ??
                          '',
                    ),
                    const Divider(height: 1),
                    InfoRow(
                      label: 'Төрсөн өдөр',
                      value: profile.employee.birthDate ?? '',
                    ),
                    const Divider(height: 1),
                    InfoRow(label: 'Хаяг', value: profile.employee.address),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SectionCard(
                title: 'Ажлын мэдээлэл',
                child: Column(
                  children: [
                    InfoRow(label: 'Ажилтны код', value: profile.employee.code),
                    const Divider(height: 1),
                    InfoRow(
                      label: 'Хэлтэс',
                      value: profile.employee.departmentName,
                    ),
                    const Divider(height: 1),
                    InfoRow(
                      label: 'Албан тушаал',
                      value: profile.employee.positionName,
                    ),
                    const Divider(height: 1),
                    InfoRow(
                      label: 'Ажлын цаг',
                      value: formatShiftRange(
                        profile.employee.workStartTime,
                        profile.employee.workEndTime,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SectionCard(
                title: 'Банкны мэдээлэл',
                child: Column(
                  children: [
                    InfoRow(label: 'Банк', value: profile.employee.bankName),
                    const Divider(height: 1),
                    InfoRow(
                      label: 'Дансны дугаар',
                      value: profile.employee.bankAccountNumber,
                    ),
                    if (!profile.completion.hasValidBankAccount) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Цалин олгоход дансны мэдээлэл бүрэн байх шаардлагатай.',
                        style: TextStyle(
                          color: AppTheme.warning,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              for (final config in anketSections(profile)) ...[
                _AnketSummaryCard(
                  config: config,
                  onTap: () => _openSection(config),
                ),
                const SizedBox(height: 12),
              ],

              _MenuCard(
                icon: Icons.star_outline,
                title: 'Хамт ажиллагчийн үнэлгээ',
                subtitle: 'Үнэлгээ өгөх, өөрийн дундажийг харах',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PeerReviewScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _MenuCard(
                icon: Icons.sticky_note_2_outlined,
                title: 'Миний тэмдэглэл',
                subtitle: 'Хувийн сануулга, хугацаатай ажлууд',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotesScreen()),
                ),
              ),
              const SizedBox(height: 12),
              _MenuCard(
                icon: Icons.notifications_none,
                title: 'Мэдэгдэл',
                subtitle: 'Хүсэлтийн шийдвэр, мэдээлэл',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
              ),

              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ChangePasswordScreen(),
                  ),
                ),
                icon: const Icon(Icons.lock_outline),
                label: const Text('Нууц үг солих'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _signOut,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.danger,
                ),
                icon: const Icon(Icons.logout),
                label: const Text('Гарах'),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.employee,
    required this.completion,
    required this.uploading,
    required this.onChangePhoto,
  });

  final Employee employee;
  final Completion completion;
  final bool uploading;
  final VoidCallback onChangePhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Stack(
            children: [
              EmployeeAvatar(
                photoUrl: employee.photo,
                initials: employee.initials,
                size: 84,
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Material(
                  color: AppTheme.brand,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: uploading ? null : onChangePhoto,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: uploading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.photo_camera_outlined,
                              size: 14,
                              color: Colors.white,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            employee.fullName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            [employee.positionName, employee.departmentName]
                .where((value) => value.isNotEmpty)
                .join(' · '),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Text(
                'Анкет бүрдэл',
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              const Spacer(),
              Text(
                '${completion.percent}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: completion.canUseAttendance
                      ? AppTheme.success
                      : AppTheme.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: completion.percent / 100,
              minHeight: 8,
              backgroundColor: AppTheme.border,
              color: completion.canUseAttendance
                  ? AppTheme.success
                  : AppTheme.warning,
            ),
          ),
          if (!completion.canUseAttendance) ...[
            const SizedBox(height: 10),
            Text(
              completion.missing.isEmpty
                  ? 'Анкетаа бүрэн болгосны дараа ирц бүртгэх боломжтой болно.'
                  : 'Дутуу: ${completion.missing.join(', ')}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.warning, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnketSummaryCard extends StatelessWidget {
  const _AnketSummaryCard({required this.config, required this.onTap});

  final AnketSectionConfig config;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _MenuCard(
      icon: config.icon,
      title: config.title,
      subtitle: config.entries.isEmpty
          ? 'Бүртгэл байхгүй'
          : '${config.entries.length} бүртгэл',
      warn: config.required && config.entries.isEmpty,
      onTap: onTap,
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.warn = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Flags a section the anket score still needs.
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.brand.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: AppTheme.brand),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (warn)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.error_outline,
                    size: 18,
                    color: AppTheme.warning,
                  ),
                ),
              const Icon(Icons.chevron_right, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
