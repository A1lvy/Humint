import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/utils/human_time.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/core/widgets/skeleton_shimmer.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/subtask.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/widgets/add_edit_task_sheet.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Full-screen detail view for a task at `/task/:id`.
class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  final String taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  final _newSubtaskController = TextEditingController();

  @override
  void dispose() {
    _newSubtaskController.dispose();
    super.dispose();
  }

  void _addSubtask(String title) async {
    final text = title.trim();
    if (text.isEmpty) return;

    final repo = ref.read(taskRepositoryProvider);
    await repo.addSubtask(taskId: widget.taskId, title: text);
    _newSubtaskController.clear();
  }

  void _onToggleSubtask(
      Subtask subtask, Task parentTask, List<Subtask> allSubtasks) async {
    final repo = ref.read(taskRepositoryProvider);
    final updated = await repo.toggleSubtask(subtask.id);

    // Check if ALL subtasks are now completed and parent task is not yet done
    if (!parentTask.isDone && updated.isDone) {
      final allOthersDone =
          allSubtasks.where((s) => s.id != subtask.id).every((s) => s.isDone);

      if (allOthersDone && mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Semua sub-tugas beres. Tandai selesai?'),
            action: SnackBarAction(
              label: 'Tandai Selesai',
              textColor: AppColors.ember,
              onPressed: () async {
                await repo.markDone(parentTask.id);
                ref.invalidate(taskByIdProvider(widget.taskId));
              },
            ),
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  void _toggleTaskDone(Task task) async {
    final repo = ref.read(taskRepositoryProvider);
    if (task.isDone) {
      await repo.markUndone(task.id);
    } else {
      await repo.markDone(task.id);
    }
    ref.invalidate(taskByIdProvider(widget.taskId));
  }

  void _confirmDelete(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tugas?'),
        content: Text(
          'Tugas "${task.title}" akan dihapus dari daftar. Kamu masih bisa membatalkannya setelah ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ember,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final repo = ref.read(taskRepositoryProvider);
      await repo.softDelete(task.id);
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Tugas dihapus'),
            action: SnackBarAction(
              label: 'Batalkan',
              textColor: AppColors.ember,
              onPressed: () async {
                await repo.restore(task.id);
              },
            ),
          ),
        );
      }
    }
  }

  String _formatReminder(int? minutes) =>
      NotificationService.formatReminderOffset(minutes);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    final taskAsync = ref.watch(taskByIdProvider(widget.taskId));
    final subtasksAsync = ref.watch(subtasksProvider(widget.taskId));
    final subjectsAsync = ref.watch(subjectsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            PhosphorIconsRegular.caretLeft,
            color: ink,
            size: 24,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        title: Text(
          'Detail Tugas',
          style: AppTextTheme.title(color: ink),
        ),
        actions: [
          taskAsync.when(
            data: (task) {
              if (task == null || task.isDeleted) {
                return const SizedBox.shrink();
              }
              return Row(
                children: [
                  IconButton(
                    icon: Icon(
                      PhosphorIconsRegular.pencilSimple,
                      color: ink,
                      size: 22,
                    ),
                    tooltip: 'Edit Tugas',
                    onPressed: () async {
                      final updated = await AddEditTaskSheet.show(
                        context,
                        taskToEdit: task,
                      );
                      if (updated != null) {
                        ref.invalidate(taskByIdProvider(widget.taskId));
                      }
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      PhosphorIconsRegular.trash,
                      color: inkMuted,
                      size: 22,
                    ),
                    tooltip: 'Hapus Tugas',
                    onPressed: () => _confirmDelete(task),
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: taskAsync.when(
        data: (task) {
          if (task == null || task.isDeleted) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: EmptyStateWidget(
                  icon: PhosphorIconsRegular.warningCircle,
                  title: 'Tugas Tidak Ditemukan',
                  description:
                      'Tugas ini mungkin telah dihapus atau ID tidak valid.',
                  action: ElevatedButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.home);
                      }
                    },
                    child: const Text('Kembali'),
                  ),
                ),
              ),
            );
          }

          return subjectsAsync.when(
            data: (subjects) {
              final subject = subjects.cast<Subject?>().firstWhere(
                    (s) => s?.id == task.subjectId,
                    orElse: () => null,
                  );

              return subtasksAsync.when(
                data: (subtasks) => _buildDetailBody(
                  task: task,
                  subject: subject,
                  subtasks: subtasks,
                  ink: ink,
                  inkMuted: inkMuted,
                  isDark: isDark,
                ),
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (err, _) => Center(
                  child: Text('Gagal memuat sub-tugas: $err'),
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (err, _) => Center(
              child: Text('Gagal memuat mata pelajaran: $err'),
            ),
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonShimmer(height: 32, borderRadius: 8),
              SizedBox(height: 16),
              SkeletonShimmer(height: 80, borderRadius: 16),
              SizedBox(height: 16),
              SkeletonShimmer(height: 120, borderRadius: 16),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Text('Terjadi kesalahan: $err'),
        ),
      ),
    );
  }

  Widget _buildDetailBody({
    required Task task,
    required Subject? subject,
    required List<Subtask> subtasks,
    required Color ink,
    required Color inkMuted,
    required bool isDark,
  }) {
    final completedSubtasksCount = subtasks.where((s) => s.isDone).length;
    final progress =
        subtasks.isEmpty ? 0.0 : completedSubtasksCount / subtasks.length;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
      children: [
        // ── Main Card (Title, Badges, Notes) ────────────────────────────────
        GlassSurface(
          variant: GlassVariant.card,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Badges Row: Subject + Priority
              Row(
                children: [
                  if (subject != null) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: subject.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        subject.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextTheme.label(color: inkMuted),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: Text(
                        'Tanpa Mata Pelajaran',
                        style: AppTextTheme.label(color: inkMuted),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  _buildPriorityPill(task.priority, isDark),
                ],
              ),

              const SizedBox(height: 16),

              // Title
              Text(
                task.title,
                style: AppTextTheme.title(color: ink).copyWith(
                  decoration: task.isDone ? TextDecoration.lineThrough : null,
                ),
              ),

              // Notes if present
              if (task.note != null && task.note!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Text(
                    task.note!,
                    style: AppTextTheme.body(color: ink),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                Text(
                  'Tidak ada catatan tambahan.',
                  style: AppTextTheme.meta(
                    color: inkMuted.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Deadline & Reminder Info Card ───────────────────────────────────
        GlassSurface(
          variant: GlassVariant.card,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              // Deadline Row
              Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.clock,
                    size: 20,
                    color: task.isOverdue ? AppColors.ember : inkMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tenggat Waktu',
                          style: AppTextTheme.meta(color: inkMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          task.dueAt != null
                              ? HumanTime.format(task.dueAt!)
                              : 'Tidak ada tenggat',
                          style: AppTextTheme.body(
                            color: task.isOverdue ? AppColors.ember : ink,
                          ).copyWith(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const Divider(height: 24, thickness: 0.5),

              // Reminder Row
              Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.bell,
                    size: 20,
                    color: task.reminderOffsetMinutes != null
                        ? AppColors.ember
                        : inkMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengingat Notifikasi',
                          style: AppTextTheme.meta(color: inkMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatReminder(task.reminderOffsetMinutes),
                          style: AppTextTheme.body(color: ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // ── Subtasks Section ────────────────────────────────────────────────
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Sub-tugas (Checklist)',
              style: AppTextTheme.label(color: inkMuted),
            ),
            if (subtasks.isNotEmpty)
              Text(
                '$completedSubtasksCount/${subtasks.length} selesai',
                style: AppTextTheme.meta(color: inkMuted),
              ),
          ],
        ),

        if (subtasks.isNotEmpty) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.08),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.ember),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Subtask Items List
        ...subtasks.map(
          (subtask) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassSurface(
              variant: GlassVariant.card,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _onToggleSubtask(subtask, task, subtasks),
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        children: [
                          Icon(
                            subtask.isDone
                                ? PhosphorIconsFill.checkCircle
                                : PhosphorIconsRegular.circle,
                            size: 22,
                            color: subtask.isDone ? AppColors.ember : inkMuted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              subtask.title,
                              style: AppTextTheme.body(
                                color: subtask.isDone ? inkMuted : ink,
                              ).copyWith(
                                decoration: subtask.isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      PhosphorIconsRegular.trash,
                      size: 16,
                      color: inkMuted.withValues(alpha: 0.6),
                    ),
                    onPressed: () async {
                      final repo = ref.read(taskRepositoryProvider);
                      await repo.deleteSubtask(subtask.id);
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 8),

        // Add subtask input field
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _newSubtaskController,
                textInputAction: TextInputAction.done,
                onSubmitted: _addSubtask,
                style: AppTextTheme.body(color: ink),
                decoration: InputDecoration(
                  hintText: 'Tambah sub-tugas baru... (Enter)',
                  hintStyle: AppTextTheme.body(
                    color: inkMuted.withValues(alpha: 0.6),
                  ),
                  filled: true,
                  fillColor: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.black.withValues(alpha: 0.03),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.08),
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
              onPressed: () => _addSubtask(_newSubtaskController.text),
              icon: const Icon(PhosphorIconsRegular.plus, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.ember,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 32),

        // ── Main Completion Toggle Button ───────────────────────────────────
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () => _toggleTaskDone(task),
            icon: Icon(
              task.isDone
                  ? PhosphorIconsRegular.arrowCounterClockwise
                  : PhosphorIconsRegular.check,
              size: 20,
            ),
            label: Text(
              task.isDone ? 'Batalkan Selesai' : 'Tandai Selesai',
              style: AppTextTheme.label(color: Colors.white).copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: task.isDone
                  ? inkMuted.withValues(alpha: 0.8)
                  : AppColors.ember,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPriorityPill(Priority priority, bool isDark) {
    final (label, color) = switch (priority) {
      Priority.urgent => ('MENDESAK', AppColors.ember),
      Priority.important => ('PENTING', isDark ? Colors.white : Colors.black87),
      Priority.normal => ('BIASA', AppColors.inkMutedLight),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: AppTextTheme.overline(color: color),
      ),
    );
  }
}
