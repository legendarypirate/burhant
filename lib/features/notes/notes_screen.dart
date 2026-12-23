import 'package:flutter/material.dart';

import '../../models/hr_extras.dart';
import '../../services/api_exception.dart';
import '../../services/hr_repository.dart';
import '../../theme/app_theme.dart';
import '../../theme/formatters.dart';
import '../../widgets/app_widgets.dart';

/// Private notes with optional deadlines — visible only to the employee.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<PersonalNote> _notes = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final notes = await HrRepository.instance.notes();
      if (mounted) {
        setState(() {
          _notes = notes;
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
          _error = 'Тэмдэглэл авахад алдаа гарлаа';
          _loading = false;
        });
      }
    }
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } on ApiException catch (e) {
      if (mounted) showTopMessage(context, e.message, isError: true);
    } catch (_) {
      if (mounted) showTopMessage(context, failure, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    final draft = await showModalBottomSheet<_NoteDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _NoteSheet(),
    );
    if (draft == null) return;

    await _run(
      () => HrRepository.instance.createNote(
        title: draft.title,
        body: draft.body,
        dueDate: draft.dueDate,
      ),
      'Тэмдэглэл нэмэхэд алдаа гарлаа',
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = todayWorkDate();

    return Scaffold(
      appBar: AppBar(title: const Text('Тэмдэглэл')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _add,
        backgroundColor: AppTheme.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Нэмэх'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            if (_loading)
              const LoadingView()
            else if (_error != null)
              ErrorNotice(message: _error!, onRetry: _load)
            else if (_notes.isEmpty)
              const EmptyState(
                message: 'Тэмдэглэл байхгүй байна',
                icon: Icons.sticky_note_2_outlined,
              )
            else
              for (final note in _notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NoteCard(
                    note: note,
                    overdue: !note.isDone &&
                        note.dueDate != null &&
                        note.dueDate!.compareTo(today) < 0,
                    onToggle: _busy
                        ? null
                        : () => _run(
                              () => HrRepository.instance.setNoteDone(
                                note.id,
                                isDone: !note.isDone,
                              ),
                              'Шинэчлэхэд алдаа гарлаа',
                            ),
                    onDelete: _busy
                        ? null
                        : () => _run(
                              () => HrRepository.instance.deleteNote(note.id),
                              'Устгахад алдаа гарлаа',
                            ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.overdue,
    required this.onToggle,
    required this.onDelete,
  });

  final PersonalNote note;
  final bool overdue;
  final VoidCallback? onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: onToggle,
            icon: Icon(
              note.isDone
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color: note.isDone ? AppTheme.success : AppTheme.textMuted,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: note.isDone ? AppTheme.textMuted : null,
                      decoration: note.isDone
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (note.body.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        note.body,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  if (note.dueDate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 13,
                            color: overdue
                                ? AppTheme.danger
                                : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            overdue
                                ? '${note.dueDate} · хугацаа хэтэрсэн'
                                : '${note.dueDate}',
                            style: TextStyle(
                              fontSize: 11,
                              color: overdue
                                  ? AppTheme.danger
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: AppTheme.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteDraft {
  const _NoteDraft({required this.title, this.body, this.dueDate});
  final String title;
  final String? body;
  final String? dueDate;
}

class _NoteSheet extends StatefulWidget {
  const _NoteSheet();

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  String? _dueDate;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final today = nowUb();
    final current = _dueDate == null ? null : DateTime.tryParse(_dueDate!);

    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 2, 12, 31),
      helpText: 'Хугацаа',
    );
    if (picked == null) return;

    setState(() => _dueDate = formatWorkDate(picked));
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
              const Text(
                'Тэмдэглэл нэмэх',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Гарчиг *'),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Гарчиг бичнэ үү'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _body,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Тайлбар'),
              ),
              const SizedBox(height: 12),
              ListTile(
                onTap: _pickDueDate,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.event_outlined,
                  size: 20,
                  color: AppTheme.brand,
                ),
                title: const Text('Хугацаа', style: TextStyle(fontSize: 14)),
                trailing: Text(
                  _dueDate ?? 'Сонгох',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  Navigator.of(context).pop(
                    _NoteDraft(
                      title: _title.text.trim(),
                      body: _body.text.trim().isEmpty
                          ? null
                          : _body.text.trim(),
                      dueDate: _dueDate,
                    ),
                  );
                },
                child: const Text('Хадгалах'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
