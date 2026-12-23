import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/profile.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../services/session_store.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';

/// Lets the employee fill in the parts of the anket HR does not own.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

const _banks = [
  'Хаан банк',
  'Голомт банк',
  'Худалдаа хөгжлийн банк',
  'Төрийн банк',
  'Хас банк',
  'Ариг банк',
  'Капитрон банк',
  'М банк',
];

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _lastName = TextEditingController(
    text: widget.profile.employee.lastName,
  );
  late final _firstName = TextEditingController(
    text: widget.profile.employee.firstName,
  );
  late final _registerNo = TextEditingController(
    text: widget.profile.employee.registerNo,
  );
  late final _phone = TextEditingController(
    text: widget.profile.employee.phone,
  );
  late final _email = TextEditingController(
    text: widget.profile.employee.email,
  );
  late final _address = TextEditingController(
    text: widget.profile.employee.address,
  );
  late final _bankAccount = TextEditingController(
    text: widget.profile.employee.bankAccountNumber,
  );

  late String _gender = widget.profile.employee.gender;
  late String _bankName = widget.profile.employee.bankName;
  late String? _birthDate = widget.profile.employee.birthDate;

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _lastName.dispose();
    _firstName.dispose();
    _registerNo.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _bankAccount.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = nowUb();
    final current = _birthDate == null ? null : DateTime.tryParse(_birthDate!);

    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 15, 12, 31),
      helpText: 'Төрсөн өдөр',
    );
    if (picked == null) return;

    setState(() => _birthDate = formatWorkDate(picked));
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final payload = await HrRepository.instance.updateProfile({
        'lastName': _lastName.text.trim(),
        'firstName': _firstName.text.trim(),
        'registerNo': _registerNo.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),
        'address': _address.text.trim(),
        'gender': _gender,
        'birthDate': _birthDate ?? '',
        'bankName': _bankName,
        'bankAccountNumber': _bankAccount.text.trim(),
      });
      SessionStore.instance.adopt(payload);

      if (!mounted) return;
      Navigator.of(context).pop(true);
      showTopMessage(context, 'Мэдээлэл хадгалагдлаа');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Хадгалахад алдаа гарлаа');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Мэдээлэл засах')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) ...[
                ErrorNotice(message: _error!),
                const SizedBox(height: 16),
              ],

              SectionCard(
                title: 'Хувийн мэдээлэл',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _lastName,
                      decoration: const InputDecoration(labelText: 'Овог *'),
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Овгоо оруулна уу'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _firstName,
                      decoration: const InputDecoration(labelText: 'Нэр *'),
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Нэрээ оруулна уу'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _registerNo,
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(10),
                        UpperCaseTextFormatter(),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Регистрийн дугаар',
                        hintText: 'АБ12345678',
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        return RegExp(r'^[А-ЯӨҮЁ]{2}\d{8}$').hasMatch(text)
                            ? null
                            : 'Регистр (2 кирилл үсэг + 8 тоо) буруу байна';
                      },
                    ),
                    const SizedBox(height: 14),
                    _GenderSelector(
                      value: _gender,
                      onChanged: (value) => setState(() => _gender = value),
                    ),
                    const SizedBox(height: 14),
                    ListTile(
                      onTap: _pickBirthDate,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.cake_outlined,
                        size: 20,
                        color: AppTheme.brand,
                      ),
                      title: const Text(
                        'Төрсөн өдөр',
                        style: TextStyle(fontSize: 14),
                      ),
                      trailing: Text(
                        _birthDate ?? 'Сонгох',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SectionCard(
                title: 'Холбоо барих',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(8),
                      ],
                      decoration: const InputDecoration(labelText: 'Утас *'),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.length != 8) {
                          return '8 оронтой дугаар оруулна уу';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'И-мэйл'),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(text)
                            ? null
                            : 'И-мэйл буруу байна';
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _address,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Гэрийн хаяг',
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
                    DropdownButtonFormField<String>(
                      initialValue: _bankName.isEmpty ? null : _bankName,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Банк'),
                      items: [
                        for (final bank in _banks)
                          DropdownMenuItem(value: bank, child: Text(bank)),
                      ],
                      onChanged: (value) =>
                          setState(() => _bankName = value ?? ''),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _bankAccount,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Дансны дугаар',
                        helperText: '10 оронтой',
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        return text.length == 10
                            ? null
                            : 'Данс 10 оронтой байх ёстой';
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Text('Хадгалах'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenderSelector extends StatelessWidget {
  const _GenderSelector({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final option in const [('male', 'Эрэгтэй'), ('female', 'Эмэгтэй')])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton(
                onPressed: () => onChanged(option.$1),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  backgroundColor: value == option.$1
                      ? AppTheme.brand.withValues(alpha: 0.08)
                      : null,
                  side: BorderSide(
                    color: value == option.$1 ? AppTheme.brand : AppTheme.border,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(option.$2),
              ),
            ),
          ),
      ],
    );
  }
}

/// Register numbers are stored upper-case.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
