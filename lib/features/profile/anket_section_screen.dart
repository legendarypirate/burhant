import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/profile.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../services/session_store.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';

enum AnketFieldKind { text, number, phone, date }

class AnketField {
  const AnketField({
    required this.key,
    required this.label,
    this.kind = AnketFieldKind.text,
    this.required = false,
  });

  final String key;
  final String label;
  final AnketFieldKind kind;
  final bool required;
}

/// Describes one anket sub-section so a single screen can edit all of them.
class AnketSectionConfig {
  const AnketSectionConfig({
    required this.path,
    required this.title,
    required this.icon,
    required this.fields,
    required this.entries,
    this.required = false,
  });

  final String path;
  final String title;
  final IconData icon;
  final List<AnketField> fields;
  final List<AnketEntry> entries;

  /// Whether the anket completion score expects at least one row here.
  final bool required;
}

List<AnketSectionConfig> anketSections(Profile profile) => [
      AnketSectionConfig(
        path: 'schools',
        title: 'Боловсрол',
        icon: Icons.school_outlined,
        required: true,
        entries: profile.schools,
        fields: const [
          AnketField(key: 'name', label: 'Сургуулийн нэр', required: true),
          AnketField(key: 'profession', label: 'Мэргэжил'),
          AnketField(key: 'degree', label: 'Боловсролын зэрэг'),
          AnketField(
            key: 'startYear',
            label: 'Элссэн он',
            kind: AnketFieldKind.number,
          ),
          AnketField(
            key: 'endYear',
            label: 'Төгссөн он',
            kind: AnketFieldKind.number,
          ),
        ],
      ),
      AnketSectionConfig(
        path: 'awards',
        title: 'Шагнал, урамшуулал',
        icon: Icons.emoji_events_outlined,
        entries: profile.awards,
        fields: const [
          AnketField(key: 'name', label: 'Шагналын нэр', required: true),
          AnketField(key: 'type', label: 'Төрөл'),
          AnketField(
            key: 'awardedAt',
            label: 'Гардуулсан огноо',
            kind: AnketFieldKind.date,
          ),
          AnketField(key: 'note', label: 'Тэмдэглэл'),
        ],
      ),
      AnketSectionConfig(
        path: 'families',
        title: 'Гэр бүлийн мэдээлэл',
        icon: Icons.family_restroom_outlined,
        entries: profile.families,
        fields: const [
          AnketField(key: 'fullName', label: 'Овог нэр', required: true),
          AnketField(key: 'relationType', label: 'Хамаарал', required: true),
          AnketField(
            key: 'birthDate',
            label: 'Төрсөн өдөр',
            kind: AnketFieldKind.date,
          ),
          AnketField(key: 'phone', label: 'Утас', kind: AnketFieldKind.phone),
          AnketField(key: 'occupation', label: 'Ажил, мэргэжил'),
        ],
      ),
      AnketSectionConfig(
        path: 'emergency-contacts',
        title: 'Яаралтай холбоо барих',
        icon: Icons.contact_phone_outlined,
        required: true,
        entries: profile.emergencyContacts,
        fields: const [
          AnketField(key: 'fullName', label: 'Овог нэр', required: true),
          AnketField(
            key: 'phone',
            label: 'Утас',
            kind: AnketFieldKind.phone,
            required: true,
          ),
          AnketField(key: 'relationType', label: 'Хамаарал'),
        ],
      ),
    ];

class AnketSectionScreen extends StatefulWidget {
  const AnketSectionScreen({super.key, required this.config});

  final AnketSectionConfig config;

  @override
  State<AnketSectionScreen> createState() => _AnketSectionScreenState();
}

class _AnketSectionScreenState extends State<AnketSectionScreen> {
  late AnketSectionConfig _config = widget.config;
  bool _busy = false;

  Future<void> _reload() async {
    final profile = await SessionStore.instance.refresh();
    final refreshed = anketSections(profile).firstWhere(
      (section) => section.path == _config.path,
    );
    if (mounted) setState(() => _config = refreshed);
  }

  Future<void> _add() async {
    final values = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AnketEntrySheet(config: _config),
    );
    if (values == null) return;

    setState(() => _busy = true);
    try {
      await HrRepository.instance.addAnketEntry(_config.path, values);
      await _reload();
      if (mounted) showTopMessage(context, 'Мэдээлэл нэмэгдлээ');
    } on ApiException catch (e) {
      if (mounted) showTopMessage(context, e.message, isError: true);
    } catch (_) {
      if (mounted) showTopMessage(context, 'Нэмэхэд алдаа гарлаа', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(AnketEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Устгах'),
        content: Text('"${entry.title}" мэдээллийг устгах уу?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Болих'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await HrRepository.instance.deleteAnketEntry(_config.path, entry.id);
      await _reload();
      if (mounted) showTopMessage(context, 'Мэдээлэл устгагдлаа');
    } on ApiException catch (e) {
      if (mounted) showTopMessage(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        showTopMessage(context, 'Устгахад алдаа гарлаа', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_config.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _add,
        backgroundColor: AppTheme.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Нэмэх'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
            if (_config.required && _config.entries.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Анкет бүрэн болохын тулд энэ хэсэгт хамгийн багадаа '
                  'нэг бүртгэл шаардлагатай.',
                  style: TextStyle(fontSize: 13, color: AppTheme.warning),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (_config.entries.isEmpty)
              EmptyState(
                message: 'Бүртгэл байхгүй байна',
                icon: _config.icon,
              )
            else
              for (final entry in _config.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    decoration: AppTheme.cardDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.title.isEmpty ? '—' : entry.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (entry.subtitle.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    entry.subtitle,
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              if (entry.trailing.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    entry.trailing,
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Устгах',
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppTheme.danger,
                            size: 20,
                          ),
                          onPressed: _busy ? null : () => _delete(entry),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _AnketEntrySheet extends StatefulWidget {
  const _AnketEntrySheet({required this.config});

  final AnketSectionConfig config;

  @override
  State<_AnketEntrySheet> createState() => _AnketEntrySheetState();
}

class _AnketEntrySheetState extends State<_AnketEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.config.fields)
      field.key: TextEditingController(),
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(AnketField field) async {
    final now = nowUb();
    final current = DateTime.tryParse(_controllers[field.key]!.text);

    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: field.label,
    );
    if (picked == null) return;

    setState(() => _controllers[field.key]!.text = formatWorkDate(picked));
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final values = <String, dynamic>{};
    for (final field in widget.config.fields) {
      final text = _controllers[field.key]!.text.trim();
      if (text.isEmpty) continue;
      values[field.key] = field.kind == AnketFieldKind.number
          ? int.tryParse(text)
          : text;
    }
    Navigator.of(context).pop(values);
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
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.config.title} нэмэх',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),

              for (final field in widget.config.fields) ...[
                TextFormField(
                  controller: _controllers[field.key],
                  readOnly: field.kind == AnketFieldKind.date,
                  onTap: field.kind == AnketFieldKind.date
                      ? () => _pickDate(field)
                      : null,
                  keyboardType: switch (field.kind) {
                    AnketFieldKind.number => TextInputType.number,
                    AnketFieldKind.phone => TextInputType.phone,
                    _ => TextInputType.text,
                  },
                  inputFormatters: switch (field.kind) {
                    AnketFieldKind.number => [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                    AnketFieldKind.phone => [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(8),
                      ],
                    _ => null,
                  },
                  decoration: InputDecoration(
                    labelText: field.required
                        ? '${field.label} *'
                        : field.label,
                    suffixIcon: field.kind == AnketFieldKind.date
                        ? const Icon(Icons.event_outlined, size: 20)
                        : null,
                  ),
                  validator: (value) => field.required &&
                          (value?.trim().isEmpty ?? true)
                      ? '${field.label} шаардлагатай'
                      : null,
                ),
                const SizedBox(height: 12),
              ],

              const SizedBox(height: 4),
              FilledButton(onPressed: _submit, child: const Text('Хадгалах')),
            ],
          ),
        ),
      ),
    );
  }
}
