import 'package:flutter/material.dart';

import '../../models/profile.dart';
import '../../services/session_store.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';
import 'profile_edit_screen.dart';

enum ProfileDetailsKind { personal, work, bank }

/// Read-only personal, work or bank details, built from the already loaded
/// profile (no extra API call). Personal and bank open the existing
/// [ProfileEditScreen]; work details are owned by HR and have no Засах.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({
    super.key,
    required this.kind,
    required this.profile,
    this.revealAccount = false,
  });

  final ProfileDetailsKind kind;
  final Profile profile;

  /// Start with the bank number shown (used by previews).
  final bool revealAccount;

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  late Profile _profile = widget.profile;
  late bool _showAccount = widget.revealAccount;

  String get _title => switch (widget.kind) {
    ProfileDetailsKind.personal => 'Хувийн мэдээлэл',
    ProfileDetailsKind.work => 'Ажлын мэдээлэл',
    ProfileDetailsKind.bank => 'Банкны мэдээлэл',
  };

  bool get _editable => widget.kind != ProfileDetailsKind.work;

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProfileEditScreen(profile: _profile)),
    );
    // The edit screen already stored the saved profile in the session.
    if (saved == true && mounted) {
      setState(() => _profile = SessionStore.instance.profile ?? _profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final employee = _profile.employee;

    final rows = switch (widget.kind) {
      ProfileDetailsKind.personal => [
        InfoRow(label: 'Овог', value: employee.lastName),
        InfoRow(label: 'Нэр', value: employee.firstName),
        InfoRow(label: 'Регистр', value: employee.registerNo),
        InfoRow(label: 'Утас', value: employee.phone),
        InfoRow(label: 'И-мэйл', value: employee.email),
        InfoRow(
          label: 'Хүйс',
          value:
              const {'male': 'Эрэгтэй', 'female': 'Эмэгтэй'}[employee.gender] ??
              '',
        ),
        InfoRow(label: 'Төрсөн өдөр', value: employee.birthDate ?? ''),
        InfoRow(label: 'Хаяг', value: employee.address),
      ],
      ProfileDetailsKind.work => [
        InfoRow(label: 'Ажилтны код', value: employee.code),
        InfoRow(label: 'Хэлтэс', value: employee.departmentName),
        InfoRow(label: 'Албан тушаал', value: employee.positionName),
        InfoRow(
          label: 'Ажлын цаг',
          value: formatShiftRange(employee.workStartTime, employee.workEndTime),
        ),
      ],
      ProfileDetailsKind.bank => [
        InfoRow(label: 'Банк', value: employee.bankName),
        _accountRow(employee.bankAccountNumber),
      ],
    };

    return Scaffold(
      appBar: AppBar(title: AppBarTitle(_title)),
      // Scrolls to the screen edge; the home-bar space is in the padding
      // (zero when the Засах bar sits there instead).
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTheme.gutter,
          4,
          AppTheme.gutter,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          for (final row in rows)
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.border)),
              ),
              child: row,
            ),
          if (widget.kind == ProfileDetailsKind.bank &&
              !_profile.completion.hasValidBankAccount) ...[
            const SizedBox(height: 20),
            const NoticePanel(
              tone: NoticeTone.warning,
              icon: Icons.error_outline_rounded,
              lines: ['Цалин олгоход дансны мэдээлэл бүрэн байх шаардлагатай.'],
            ),
          ],
        ],
      ),
      bottomNavigationBar: _editable
          ? BottomActionBar(
              child: PrimaryButton(
                label: 'Засах',
                icon: Icons.edit_outlined,
                onPressed: _edit,
              ),
            )
          : null,
    );
  }

  Widget _accountRow(String number) {
    final hasNumber = number.trim().isNotEmpty;
    return InfoRow(
      label: 'Дансны дугаар',
      value: hasNumber && !_showAccount ? maskAccountNumber(number) : number,
      trailing: hasNumber
          ? IconButton(
              tooltip: _showAccount
                  ? 'Дансны дугаар нуух'
                  : 'Дансны дугаар харах',
              onPressed: () => setState(() => _showAccount = !_showAccount),
              icon: Icon(
                _showAccount
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppTheme.textMuted,
              ),
            )
          : null,
    );
  }
}
