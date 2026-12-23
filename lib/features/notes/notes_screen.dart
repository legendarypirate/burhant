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

    return NotesView(
      notes: _notes,
      loading: _loading,
      busy: _busy,
      error: _error,
      today: today,
      onRefresh: _load,
      onAdd: _add,
      onToggle: (note) => _run(
        () => HrRepository.instance.setNoteDone(note.id, isDone: !note.isDone),
        'Шинэчлэхэд алдаа гарлаа',
      ),
      onDelete: (note) => _run(
        () => HrRepository.instance.deleteNote(note.id),
        'Устгахад алдаа гарлаа',
      ),
    );
  }
}

/// The Тэмдэглэл list itself. Purely presentational.
class NotesView extends StatelessWidget {
  const NotesView({
    super.key,
    required this.notes,
    required this.loading,
    required this.busy,
    required this.error,
    required this.today,
    required this.onRefresh,
    required this.onAdd,
    required this.onToggle,
    required this.onDelete,
  });

  final List<PersonalNote> notes;
  final bool loading;
  final bool busy;
  final String? error;

  /// "YYYY-MM-DD" used to flag overdue notes.
  final String today;
  final Future<void> Function() onRefresh;
  final VoidCallback onAdd;
  final void Function(PersonalNote) onToggle;
  final void Function(PersonalNote) onDelete;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppBarTitle('Тэмдэглэл')),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.gutter,
            4,
            AppTheme.gutter,
            24,
          ),
          children: [
            if (loading)
              const LoadingView()
            else if (error != null)
              ErrorNotice(message: error!, onRetry: onRefresh)
            else if (notes.isEmpty)
              const EmptyState(
                message: 'Тэмдэглэл байхгүй байна',
                icon: Icons.sticky_note_2_outlined,
              )
            else
              for (final note in notes)
                _NoteCard(
                  note: note,
                  overdue: !note.isDone &&
                      note.dueDate != null &&
                      note.dueDate!.compareTo(today) < 0,
                  onToggle: busy ? null : () => onToggle(note),
                  onDelete: busy ? null : () => onDelete(note),
                ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: 'Нэмэх',
          icon: Icons.add_rounded,
          loading: busy,
          onPressed: onAdd,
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
    final dueColor = overdue ? AppTheme.danger : AppTheme.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            tooltip: note.isDone ? 'Дуусаагүй болгох' : 'Дууссан гэж тэмдэглэх',
            onPressed: onToggle,
            icon: Icon(
              note.isDone
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked,
              color: note.isDone ? AppTheme.success : AppTheme.textMuted,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    style: TextStyle(
                      fontSize: 16,
                      height: 22 / 16,
                      fontWeight: FontWeight.w600,
                      color: note.isDone ? AppTheme.textMuted : null,
                      decoration:
                          note.isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (note.body.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        note.body,
                        style: const TextStyle(fontSize: 15, height: 22 / 15),
                      ),
                    ),
                  if (note.dueDate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Icon(
                            overdue
                                ? Icons.error_outline_rounded
                                : Icons.schedule_outlined,
                            size: 16,
                            color: dueColor,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              overdue
                                  ? '${note.dueDate} · хугацаа хэтэрсэн'
                                  : '${note.dueDate}',
                              style: TextStyle(
                                fontSize: 13,
                                color: dueColor,
                                fontWeight: overdue
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                fontFeatures: AppTheme.tabular,
                              ),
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
            tooltip: 'Устгах',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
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
        left: AppTheme.gutter,
        right: AppTheme.gutter,
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.paddingOf(context).bottom +
            16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Тэмдэглэл нэмэх',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Гарчиг',
                required: true,
                child: TextFormField(
                  controller: _title,
                  style: const TextStyle(fontSize: 16),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Гарчиг бичнэ үү'
                      : null,
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Тайлбар',
                child: TextFormField(
                  controller: _body,
                  maxLines: 3,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(height: 8),
              PickerRow(
                label: 'Хугацаа',
                value: _dueDate ?? 'Сонгох',
                icon: Icons.event_outlined,
                onTap: _pickDueDate,
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Хадгалах',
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The "Тэмдэглэл нэмэх" sheet, for previews. The screen opens the same
/// sheet itself.
class NoteSheet extends StatelessWidget {
  const NoteSheet({super.key});

  @override
  Widget build(BuildContext context) => const _NoteSheet();
}
