import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/utils/date_utils.dart';
import 'package:humint/core/utils/human_time.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/voice/domain/parsed_voice_task.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Outcome of the voice confirmation & editing sheet.
@immutable
class VoiceConfirmationResult {
  const VoiceConfirmationResult({
    this.savedTask,
    this.shouldRerecord = false,
  });

  final Task? savedTask;
  final bool shouldRerecord;
}

/// Modal bottom sheet for creating or editing tasks.
///
/// Implements:
/// - Title with autofocus in create mode and non-empty/non-whitespace validation.
/// - Multiline notes.
/// - Subject selection from [subjectsProvider] with subject color badges.
/// - Quick deadline presets (Hari ini 23.59, Besok, Jumat, Minggu depan) and manual date/time picker.
/// - Priority selection: Biasa (normal), Penting (important), Mendesak (urgent).
/// - Subtask checklist with Enter-to-add support.
/// - Deadline-relative reminder offset (disabled when no deadline exists).
/// - Safe error handling and duplicate submission prevention.
class AddEditTaskSheet extends ConsumerStatefulWidget {
  const AddEditTaskSheet({
    super.key,
    this.taskToEdit,
    this.initialVoiceDraft,
  });

  /// Optional existing task to edit. When null, the sheet creates a new task.
  final Task? taskToEdit;

  /// Optional voice-parsed draft when confirming a Voice-to-Task capture.
  final ParsedVoiceTask? initialVoiceDraft;

  /// Helper to display this sheet as a modal bottom sheet.
  static Future<Task?> show(BuildContext context, {Task? taskToEdit}) {
    return showModalBottomSheet<Task>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (ctx) => AddEditTaskSheet(taskToEdit: taskToEdit),
    );
  }

  /// Displays the confirmation & editing sheet pre-filled from [draft],
  /// returning a [VoiceConfirmationResult] (saved task or re-record request).
  static Future<VoiceConfirmationResult?> showVoiceConfirmation(
    BuildContext context, {
    required ParsedVoiceTask draft,
  }) {
    return showModalBottomSheet<VoiceConfirmationResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (ctx) => AddEditTaskSheet(initialVoiceDraft: draft),
    );
  }

  @override
  ConsumerState<AddEditTaskSheet> createState() => _AddEditTaskSheetState();
}

class _AddEditTaskSheetState extends ConsumerState<AddEditTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late final TextEditingController _subtaskInputController;

  String? _selectedSubjectId;
  DateTime? _selectedDueAt;
  Priority _selectedPriority = Priority.normal;
  int? _selectedReminderOffset;

  /// Local subtask draft list.
  /// For create mode: holds subtask titles.
  /// For edit mode: holds tuples or tracks existing and newly added subtasks.
  final List<_SubtaskItem> _subtasks = [];
  final List<String> _deletedSubtaskIds = [];

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.taskToEdit != null;
  bool get _isVoiceDraft => widget.initialVoiceDraft != null;

  @override
  void initState() {
    super.initState();
    final task = widget.taskToEdit;
    final voiceDraft = widget.initialVoiceDraft;
    _titleController = TextEditingController(
      text: task?.title ?? voiceDraft?.title ?? '',
    );
    _noteController = TextEditingController(text: task?.note ?? '');
    _subtaskInputController = TextEditingController();

    if (task != null) {
      _selectedSubjectId = task.subjectId;
      _selectedDueAt = task.dueAt?.toLocal();
      _selectedPriority = task.priority;
      _selectedReminderOffset = task.reminderOffsetMinutes;
      _loadExistingSubtasks(task.id);
    } else if (voiceDraft != null) {
      _selectedDueAt = voiceDraft.dueAtLocal;
      _selectedPriority = voiceDraft.priority;
      _selectedReminderOffset = voiceDraft.suggestedReminderOffsetMinutes ??
          (voiceDraft.dueAtLocal != null
              ? ref.read(settingsProvider).defaultReminderOffsetMinutes
              : null);
    }
  }

  Future<void> _loadExistingSubtasks(String taskId) async {
    final repo = ref.read(taskRepositoryProvider);
    final subtasksStream = repo.watchSubtasks(taskId);
    final existing = await subtasksStream.first;
    if (mounted) {
      setState(() {
        _subtasks.addAll(
          existing.map((s) => _SubtaskItem(
                id: s.id,
                title: s.title,
                isDone: s.isDone,
                initialIsDone: s.isDone,
                isNew: false,
              )),
        );
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    _subtaskInputController.dispose();
    super.dispose();
  }

  void _addSubtask() {
    final text = _subtaskInputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _subtasks.add(_SubtaskItem(
        title: text,
        isDone: false,
        initialIsDone: false,
        isNew: true,
      ));
      _subtaskInputController.clear();
    });
  }

  void _removeSubtask(int index) {
    setState(() {
      final item = _subtasks.removeAt(index);
      if (!item.isNew && item.id != null) {
        _deletedSubtaskIds.add(item.id!);
      }
    });
  }

  void _toggleSubtask(int index) {
    setState(() {
      final item = _subtasks[index];
      _subtasks[index] = item.copyWith(isDone: !item.isDone);
    });
  }

  Future<void> _pickManualDeadline() async {
    final now = DateTime.now();
    final initialDate = _selectedDueAt ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 5)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.ember,
                ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null || !mounted) return;

    final initialTime = _selectedDueAt != null
        ? TimeOfDay.fromDateTime(_selectedDueAt!)
        : const TimeOfDay(hour: 23, minute: 59);

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.ember,
                ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted) return;

    final time = pickedTime ?? const TimeOfDay(hour: 23, minute: 59);
    _applySelectedDueAt(
      DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        time.hour,
        time.minute,
      ),
    );
  }

  void _applySelectedDueAt(DateTime dueAt) {
    final wasNull = _selectedDueAt == null;
    final defaultOffset = ref.read(settingsProvider).defaultReminderOffsetMinutes;
    setState(() {
      _selectedDueAt = dueAt;
      if (!_isEditing &&
          wasNull &&
          _selectedReminderOffset == null &&
          defaultOffset != null) {
        _selectedReminderOffset = defaultOffset;
      }
    });
  }

  Future<void> _saveTask() async {
    if (_isSaving) return;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(taskRepositoryProvider);
      final title = _titleController.text.trim();
      final note = _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim();
      final dueAtUtc = _selectedDueAt?.toUtc();

      // If no deadline is set, clear reminder offset
      final reminderOffset =
          _selectedDueAt == null ? null : _selectedReminderOffset;

      if (_isVoiceDraft && reminderOffset != null) {
        unawaited(
          ref.read(notificationServiceProvider).requestPermissionsContextually(),
        );
      }

      Task savedTask;
      if (_isEditing) {
        final existing = widget.taskToEdit!;
        final updated = existing.copyWith(
          title: title,
          note: note,
          clearNote: note == null,
          subjectId: _selectedSubjectId,
          clearSubjectId: _selectedSubjectId == null,
          dueAt: dueAtUtc,
          clearDueAt: dueAtUtc == null,
          priority: _selectedPriority,
          reminderOffsetMinutes: reminderOffset,
          clearReminderOffset: reminderOffset == null,
          updatedAt: DateTime.now().toUtc(),
        );

        savedTask = await repo.update(updated);

        // Delete removed subtasks
        for (final subtaskId in _deletedSubtaskIds) {
          await repo.deleteSubtask(subtaskId);
        }

        // Add newly created subtasks or toggle existing
        for (final item in _subtasks) {
          if (item.isNew) {
            final created = await repo.addSubtask(
              taskId: savedTask.id,
              title: item.title,
            );
            if (item.isDone) {
              await repo.toggleSubtask(created.id);
            }
          } else if (item.id != null && item.isDone != item.initialIsDone) {
            await repo.toggleSubtask(item.id!);
          }
        }
      } else {
        savedTask = await repo.create(
          title: title,
          note: note,
          subjectId: _selectedSubjectId,
          dueAt: dueAtUtc,
          priority: _selectedPriority,
          reminderOffsetMinutes: reminderOffset,
        );

        // Add all subtasks
        for (final item in _subtasks) {
          final created = await repo.addSubtask(
            taskId: savedTask.id,
            title: item.title,
          );
          if (item.isDone) {
            await repo.toggleSubtask(created.id);
          }
        }
      }

      if (mounted) {
        setState(() => _isSaving = false);
        if (_isVoiceDraft) {
          Navigator.of(context).maybePop(
            VoiceConfirmationResult(savedTask: savedTask),
          );
        } else {
          Navigator.of(context).maybePop(savedTask);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = 'Gagal menyimpan tugas. Coba lagi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final subjectsAsync = ref.watch(subjectsProvider);

    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final maxHeight = mediaQuery.size.height * 0.88;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: GlassSurface(
          variant: GlassVariant.sheet,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Drag Handle ───────────────────────────────────────────────
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: inkMuted.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // ── Header (Title + Close) ────────────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'Edit Tugas'
                            : _isVoiceDraft
                                ? 'Konfirmasi Tugas'
                                : 'Tambah Tugas',
                        style: AppTextTheme.title(color: ink),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        PhosphorIconsRegular.x,
                        color: inkMuted,
                        size: 22,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Tutup',
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, thickness: 0.5),

              // ── Form Body (Scrollable) ────────────────────────────────────
              Flexible(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isVoiceDraft)
                          Container(
                            key: const ValueKey('voice-transcript-banner'),
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.ember.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.ember.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    PhosphorIconsFill.microphone,
                                    size: 16,
                                    color: AppColors.ember,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hasil Suara',
                                        style: AppTextTheme.overline(
                                          color: AppColors.ember,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '"${widget.initialVoiceDraft!.rawTranscript}"',
                                        style: AppTextTheme.meta(color: ink),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  key: const ValueKey('voice-rerecord-button'),
                                  onPressed: () {
                                    Navigator.of(context).pop(
                                      const VoiceConfirmationResult(
                                        shouldRerecord: true,
                                      ),
                                    );
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.ember,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    minimumSize: const Size(48, 48),
                                  ),
                                  icon: const Icon(
                                    PhosphorIconsRegular.arrowCounterClockwise,
                                    size: 15,
                                  ),
                                  label: Text(
                                    'Rekam Ulang',
                                    style: AppTextTheme.label(
                                      color: AppColors.ember,
                                    ).copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Error message if any
                        if (_errorMessage != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: AppColors.ember.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.ember.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: AppTextTheme.body(color: AppColors.ember),
                            ),
                          ),

                        // 1. Task Title Input
                        Text(
                          'Judul Tugas',
                          style: AppTextTheme.label(color: inkMuted),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _titleController,
                          autofocus: !_isEditing,
                          style: AppTextTheme.taskTitle(color: ink),
                          decoration: InputDecoration(
                            hintText: 'Misal: Latihan Praktik Jaringan',
                            hintStyle: AppTextTheme.body(
                              color: inkMuted.withValues(alpha: 0.6),
                            ),
                            filled: true,
                            fillColor: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.black.withValues(alpha: 0.03),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : Colors.black.withValues(alpha: 0.08),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: AppColors.ember,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Judul tugas tidak boleh kosong';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // 2. Notes Input
                        Text(
                          'Catatan (opsional)',
                          style: AppTextTheme.label(color: inkMuted),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _noteController,
                          minLines: 2,
                          maxLines: 4,
                          style: AppTextTheme.body(color: ink),
                          decoration: InputDecoration(
                            hintText:
                                'Instruksi, tautan modul, atau detail soal...',
                            hintStyle: AppTextTheme.body(
                              color: inkMuted.withValues(alpha: 0.6),
                            ),
                            filled: true,
                            fillColor: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.black.withValues(alpha: 0.03),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : Colors.black.withValues(alpha: 0.08),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: AppColors.ember,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 3. Subject Selector
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Mata Pelajaran',
                              style: AppTextTheme.label(color: inkMuted),
                            ),
                            InkWell(
                              onTap: () => context.push(AppRoutes.subjects),
                              borderRadius: BorderRadius.circular(4),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                child: Text(
                                  'Kelola',
                                  style:
                                      AppTextTheme.meta(color: AppColors.ember),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        subjectsAsync.when(
                          data: (subjects) => _buildSubjectPicker(
                            subjects: subjects,
                            isDark: isDark,
                            ink: ink,
                            inkMuted: inkMuted,
                          ),
                          loading: () => const SizedBox(
                            height: 36,
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          ),
                          error: (_, __) => Text(
                            'Gagal memuat mata pelajaran',
                            style: AppTextTheme.meta(color: AppColors.ember),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 4. Deadline Presets & Picker
                        Text(
                          'Tenggat Waktu',
                          style: AppTextTheme.label(color: inkMuted),
                        ),
                        const SizedBox(height: 8),
                        _buildDeadlineSection(
                          isDark: isDark,
                          ink: ink,
                          inkMuted: inkMuted,
                        ),

                        const SizedBox(height: 20),

                        // 5. Priority Selector
                        Text(
                          'Prioritas',
                          style: AppTextTheme.label(color: inkMuted),
                        ),
                        const SizedBox(height: 8),
                        _buildPrioritySelector(
                          isDark: isDark,
                          ink: ink,
                          inkMuted: inkMuted,
                        ),

                        const SizedBox(height: 20),

                        // 6. Subtask Checklist
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Sub-tugas (Checklist)',
                              style: AppTextTheme.label(color: inkMuted),
                            ),
                            if (_subtasks.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Text(
                                '(${_subtasks.where((s) => s.isDone).length}/${_subtasks.length})',
                                style: AppTextTheme.meta(color: inkMuted),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        _buildSubtasksSection(
                          isDark: isDark,
                          ink: ink,
                          inkMuted: inkMuted,
                        ),

                        const SizedBox(height: 20),

                        // 7. Reminder Selector
                        Row(
                          children: [
                            Icon(
                              PhosphorIconsRegular.bell,
                              size: 16,
                              color: _selectedDueAt == null
                                  ? inkMuted.withValues(alpha: 0.4)
                                  : AppColors.ember,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Pengingat',
                              style: AppTextTheme.label(
                                color: _selectedDueAt == null
                                    ? inkMuted.withValues(alpha: 0.4)
                                    : inkMuted,
                              ),
                            ),
                            if (_selectedDueAt == null) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '(atur tenggat terlebih dahulu)',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextTheme.meta(
                                    color: inkMuted.withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        _buildReminderSelector(
                          isDark: isDark,
                          ink: ink,
                          inkMuted: inkMuted,
                        ),

                        const SizedBox(height: 28),

                        // 8. Submit Button
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveTask,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.ember,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  AppColors.ember.withValues(alpha: 0.4),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isEditing
                                        ? 'Perbarui Tugas'
                                        : 'Simpan Tugas',
                                    style: AppTextTheme.label(
                                            color: Colors.white)
                                        .copyWith(fontWeight: FontWeight.w600),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Subject Picker ────────────────────────────────────────────────────────
  Widget _buildSubjectPicker({
    required List<Subject> subjects,
    required bool isDark,
    required Color ink,
    required Color inkMuted,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          // "Tanpa Mapel" Option
          _SubjectChip(
            label: 'Tanpa Mapel',
            color: Colors.grey,
            isSelected: _selectedSubjectId == null,
            isDark: isDark,
            onTap: () {
              setState(() => _selectedSubjectId = null);
            },
          ),
          const SizedBox(width: 8),
          ...subjects.map(
            (s) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _SubjectChip(
                label: s.name,
                color: s.color,
                isSelected: _selectedSubjectId == s.id,
                isDark: isDark,
                onTap: () {
                  setState(() => _selectedSubjectId = s.id);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Deadline Presets & Picker ─────────────────────────────────────────────
  Widget _buildDeadlineSection({
    required bool isDark,
    required Color ink,
    required Color inkMuted,
  }) {
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Quick Presets Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _PresetChip(
                label: 'Hari ini 23.59',
                isSelected: _selectedDueAt != null &&
                    AppDateUtils.isSameDay(_selectedDueAt!, now),
                isDark: isDark,
                onTap: () => _applySelectedDueAt(AppDateUtils.todayEndOfDay()),
              ),
              const SizedBox(width: 8),
              _PresetChip(
                label: 'Besok',
                isSelected: _selectedDueAt != null &&
                    AppDateUtils.isSameDay(
                      _selectedDueAt!,
                      now.add(const Duration(days: 1)),
                    ),
                isDark: isDark,
                onTap: () =>
                    _applySelectedDueAt(AppDateUtils.tomorrowEndOfDay()),
              ),
              const SizedBox(width: 8),
              _PresetChip(
                label: 'Jumat',
                isSelected: _selectedDueAt != null &&
                    AppDateUtils.isSameDay(
                      _selectedDueAt!,
                      AppDateUtils.nextFriday(),
                    ),
                isDark: isDark,
                onTap: () => _applySelectedDueAt(AppDateUtils.nextFriday()),
              ),
              const SizedBox(width: 8),
              _PresetChip(
                label: 'Minggu depan',
                isSelected: _selectedDueAt != null &&
                    AppDateUtils.isSameDay(
                      _selectedDueAt!,
                      AppDateUtils.nextWeek(),
                    ),
                isDark: isDark,
                onTap: () => _applySelectedDueAt(AppDateUtils.nextWeek()),
              ),
              const SizedBox(width: 8),
              // Manual Picker Button
              InkWell(
                onTap: _pickManualDeadline,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.15)
                          : Colors.black.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.calendarBlank,
                        size: 16,
                        color: ink,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Pilih manual',
                        style: AppTextTheme.meta(color: ink),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Display selected deadline info if set
        if (_selectedDueAt != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.ember.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.ember.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  PhosphorIconsRegular.clock,
                  size: 16,
                  color: AppColors.ember,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    HumanTime.format(_selectedDueAt!),
                    style: AppTextTheme.meta(color: AppColors.ember),
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _selectedDueAt = null;
                      _selectedReminderOffset = null;
                    });
                  },
                  child: Icon(
                    PhosphorIconsRegular.xCircle,
                    size: 18,
                    color: AppColors.ember.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── Priority Selector ─────────────────────────────────────────────────────
  Widget _buildPrioritySelector({
    required bool isDark,
    required Color ink,
    required Color inkMuted,
  }) {
    return Row(
      children: [
        Expanded(
          child: _PriorityOption(
            label: 'Biasa',
            priority: Priority.normal,
            isSelected: _selectedPriority == Priority.normal,
            isDark: isDark,
            onTap: () => setState(() => _selectedPriority = Priority.normal),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PriorityOption(
            label: 'Penting',
            priority: Priority.important,
            isSelected: _selectedPriority == Priority.important,
            isDark: isDark,
            onTap: () => setState(() => _selectedPriority = Priority.important),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PriorityOption(
            label: 'Mendesak',
            priority: Priority.urgent,
            isSelected: _selectedPriority == Priority.urgent,
            isDark: isDark,
            isUrgent: true,
            onTap: () => setState(() => _selectedPriority = Priority.urgent),
          ),
        ),
      ],
    );
  }

  // ── Subtasks Section ──────────────────────────────────────────────────────
  Widget _buildSubtasksSection({
    required bool isDark,
    required Color ink,
    required Color inkMuted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // List of current subtasks
        if (_subtasks.isNotEmpty) ...[
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _subtasks.length,
            itemBuilder: (context, index) {
              final item = _subtasks[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.black.withValues(alpha: 0.02),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => _toggleSubtask(index),
                        borderRadius: BorderRadius.circular(6),
                        child: Icon(
                          item.isDone
                              ? PhosphorIconsFill.checkCircle
                              : PhosphorIconsRegular.circle,
                          size: 20,
                          color: item.isDone ? AppColors.ember : inkMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTextTheme.body(
                            color: item.isDone ? inkMuted : ink,
                          ).copyWith(
                            decoration:
                                item.isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          PhosphorIconsRegular.trash,
                          size: 16,
                          color: inkMuted.withValues(alpha: 0.6),
                        ),
                        onPressed: () => _removeSubtask(index),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],

        // Input to add new subtask
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _subtaskInputController,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _addSubtask(),
                style: AppTextTheme.body(color: ink),
                decoration: InputDecoration(
                  hintText: 'Tambah sub-tugas... (tekan Enter)',
                  hintStyle: AppTextTheme.body(
                    color: inkMuted.withValues(alpha: 0.6),
                  ),
                  filled: true,
                  fillColor: isDark
                      ? Colors.white.withValues(alpha: 0.04)
                      : Colors.black.withValues(alpha: 0.02),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.black.withValues(alpha: 0.06),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.ember,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _addSubtask,
              icon: const Icon(PhosphorIconsRegular.plus, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.08),
                foregroundColor: ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              tooltip: 'Tambah Sub-tugas',
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _selectReminder(int? minutes) async {
    setState(() => _selectedReminderOffset = minutes);
    if (minutes != null) {
      final granted = await ref
          .read(notificationServiceProvider)
          .requestPermissionsContextually();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Izin notifikasi belum aktif. Aktifkan di Pengaturan agar pengingat dapat berjalan.',
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  Future<void> _pickCustomReminder() async {
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => _CustomReminderDialog(
        initialMinutes: _selectedReminderOffset ?? 30,
      ),
    );
    if (result != null && mounted) {
      await _selectReminder(result);
    }
  }

  // ── Reminder Selector ─────────────────────────────────────────────────────
  Widget _buildReminderSelector({
    required bool isDark,
    required Color ink,
    required Color inkMuted,
  }) {
    final bool disabled = _selectedDueAt == null;

    const standardOffsets = {60, 180, 1440};
    final bool isCustomSelected = _selectedReminderOffset != null &&
        !standardOffsets.contains(_selectedReminderOffset);

    final options = [
      (label: 'Tidak ada', value: null),
      (label: '1 jam sblm', value: 60),
      (label: '3 jam sblm', value: 180),
      (label: '1 hari sblm', value: 1440),
    ];

    final bool isPastTrigger = _selectedDueAt != null &&
        _selectedReminderOffset != null &&
        NotificationService.computeTriggerTime(
              _selectedDueAt,
              _selectedReminderOffset,
            ) ==
            null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(
          opacity: disabled ? 0.45 : 1.0,
          child: IgnorePointer(
            ignoring: disabled,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  ...options.map((opt) {
                    final isSelected = _selectedReminderOffset == opt.value;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _ReminderChip(
                        label: opt.label,
                        isSelected: isSelected,
                        isDark: isDark,
                        ink: ink,
                        onTap: () => _selectReminder(opt.value),
                      ),
                    );
                  }),
                  _ReminderChip(
                    label: isCustomSelected
                        ? NotificationService.formatShortOffset(
                            _selectedReminderOffset!,
                          )
                        : 'Kustom',
                    isSelected: isCustomSelected,
                    isDark: isDark,
                    ink: ink,
                    onTap: _pickCustomReminder,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isPastTrigger) ...[
          const SizedBox(height: 8),
          Text(
            'Waktu pengingat sudah terlewat — pilih jarak lebih dekat atau ubah tenggat.',
            style: AppTextTheme.meta(color: AppColors.ember).copyWith(
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}

// ── Local Model for Draft Subtasks ───────────────────────────────────────────
class _SubtaskItem {
  const _SubtaskItem({
    this.id,
    required this.title,
    required this.isDone,
    required this.initialIsDone,
    required this.isNew,
  });

  final String? id;
  final String title;
  final bool isDone;
  final bool initialIsDone;
  final bool isNew;

  _SubtaskItem copyWith({
    String? id,
    String? title,
    bool? isDone,
    bool? initialIsDone,
    bool? isNew,
  }) {
    return _SubtaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
      initialIsDone: initialIsDone ?? this.initialIsDone,
      isNew: isNew ?? this.isNew,
    );
  }
}

class _ReminderChip extends StatelessWidget {
  const _ReminderChip({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.ink,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isDark;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.ember.withValues(alpha: 0.15)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.03)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.ember
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.08)),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: AppTextTheme.meta(
            color: isSelected ? AppColors.ember : ink,
          ),
        ),
      ),
    );
  }
}

enum _ReminderUnit {
  minutes('Menit', 1),
  hours('Jam', 60),
  days('Hari', 1440);

  const _ReminderUnit(this.label, this.multiplier);
  final String label;
  final int multiplier;
}

class _CustomReminderDialog extends StatefulWidget {
  const _CustomReminderDialog({required this.initialMinutes});

  final int initialMinutes;

  @override
  State<_CustomReminderDialog> createState() => _CustomReminderDialogState();
}

class _CustomReminderDialogState extends State<_CustomReminderDialog> {
  late TextEditingController _amountController;
  late _ReminderUnit _unit;

  @override
  void initState() {
    super.initState();
    final mins = widget.initialMinutes.clamp(1, 43200);
    if (mins % 1440 == 0) {
      _unit = _ReminderUnit.days;
      _amountController = TextEditingController(text: '${mins ~/ 1440}');
    } else if (mins % 60 == 0) {
      _unit = _ReminderUnit.hours;
      _amountController = TextEditingController(text: '${mins ~/ 60}');
    } else {
      _unit = _ReminderUnit.minutes;
      _amountController = TextEditingController(text: '$mins');
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_amountController.text.trim());
    if (value == null || value <= 0) return;
    final totalMinutes = (value * _unit.multiplier).clamp(1, 43200);
    Navigator.of(context).pop(totalMinutes);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    const quickChoices = [
      (label: '15 mnt', minutes: 15),
      (label: '30 mnt', minutes: 30),
      (label: '2 jam', minutes: 120),
      (label: '6 jam', minutes: 360),
      (label: '2 hari', minutes: 2880),
    ];

    return AlertDialog(
      title: Text(
        'Pengingat Kustom',
        style: AppTextTheme.title(color: ink),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilihan cepat',
            style: AppTextTheme.label(color: inkMuted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: quickChoices.map((q) {
              return ActionChip(
                label: Text(q.label, style: AppTextTheme.meta(color: ink)),
                onPressed: () => Navigator.of(context).pop(q.minutes),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Atau tentukan waktu sebelum tenggat',
            style: AppTextTheme.label(color: inkMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: AppTextTheme.body(color: ink),
                  decoration: const InputDecoration(hintText: '30'),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<_ReminderUnit>(
                value: _unit,
                dropdownColor: isDark ? const Color(0xFF1E232B) : Colors.white,
                items: _ReminderUnit.values
                    .map(
                      (u) => DropdownMenuItem(
                        value: u,
                        child:
                            Text(u.label, style: AppTextTheme.body(color: ink)),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _unit = val);
                },
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Batal', style: AppTextTheme.label(color: inkMuted)),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.ember,
            foregroundColor: Colors.white,
          ),
          child: Text('Pasang', style: AppTextTheme.label(color: Colors.white)),
        ),
      ],
    );
  }
}

// ── Helper Widgets ───────────────────────────────────────────────────────────

class _SubjectChip extends StatelessWidget {
  const _SubjectChip({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.03)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? color
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.08)),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextTheme.label(
                color: isSelected
                    ? (isDark ? Colors.white : Colors.black87)
                    : (isDark
                        ? AppColors.inkMutedDark
                        : AppColors.inkMutedLight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.ember.withValues(alpha: 0.15)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.03)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.ember
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.08)),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: AppTextTheme.meta(
            color: isSelected
                ? AppColors.ember
                : (isDark ? AppColors.inkDark : AppColors.inkLight),
          ),
        ),
      ),
    );
  }
}

class _PriorityOption extends StatelessWidget {
  const _PriorityOption({
    required this.label,
    required this.priority,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
    this.isUrgent = false,
  });

  final String label;
  final Priority priority;
  final bool isSelected;
  final bool isDark;
  final bool isUrgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor =
        isUrgent ? AppColors.ember : (isDark ? Colors.white : Colors.black87);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? (isUrgent
                  ? AppColors.ember.withValues(alpha: 0.18)
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.08)))
              : (isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.black.withValues(alpha: 0.02)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? (isUrgent ? AppColors.ember : activeColor)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.06)),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: AppTextTheme.label(
            color: isSelected
                ? (isUrgent ? AppColors.ember : activeColor)
                : (isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight),
          ).copyWith(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
