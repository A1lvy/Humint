import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/utils/human_time.dart';
import 'package:humint/core/widgets/glass_bead.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Interactive glass task card.
///
/// Features:
/// - GlassSurface with [GlassVariant.card] (no BackdropFilter for 60fps scrolling).
/// - [GlassBead] checkbox for completion state.
/// - Right swipe: toggle completion.
/// - Left swipe: soft deletion.
/// - Task title, subject indicator dot, human deadline badge, and priority indicator.
/// - Accessible semantics.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onToggleDone,
    required this.onDelete,
    this.subjectName,
    this.subjectColor,
    this.onTap,
    this.reduceGlass = false,
  });

  final Task task;
  final VoidCallback onToggleDone;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  final String? subjectName;
  final Color? subjectColor;
  final bool reduceGlass;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    final String? formattedDeadline =
        task.dueAt != null ? HumanTime.format(task.dueAt!) : null;

    final Color deadlineColor =
        (!task.isDone && task.isOverdue) ? AppColors.ember : inkMuted;

    final String semanticDescription = [
      task.title,
      task.isDone ? 'Sudah selesai' : 'Belum selesai',
      if (subjectName != null) 'Mata pelajaran $subjectName',
      if (formattedDeadline != null) 'Tenggat $formattedDeadline',
      if (task.priority == Priority.urgent) 'Prioritas mendesak',
      if (task.priority == Priority.important) 'Prioritas penting',
    ].join(', ');

    final Widget cardBody = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Completion bead
          GlassBead(
            isDone: task.isDone,
            onToggle: onToggleDone,
            accentColor: subjectColor ?? AppColors.ember,
            semanticLabel: task.isDone
                ? 'Tandai ${task.title} belum selesai'
                : 'Tandai ${task.title} selesai',
          ),
          const SizedBox(width: 12.0),

          // 2. Task Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextTheme.taskTitle(
                    color: task.isDone ? inkMuted : ink,
                  ).copyWith(
                    decoration: task.isDone
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 6.0),

                // Metadata row (Subject, Deadline, Priority)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    // Subject dot + label
                    if (subjectName != null && subjectColor != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8.0,
                            height: 8.0,
                            decoration: BoxDecoration(
                              color: subjectColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          Text(
                            subjectName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextTheme.meta(color: inkMuted),
                          ),
                        ],
                      ),

                    // Deadline badge
                    if (formattedDeadline != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsRegular.clock,
                            size: 13.0,
                            color: deadlineColor,
                          ),
                          const SizedBox(width: 4.0),
                          Text(
                            formattedDeadline,
                            style: AppTextTheme.meta(color: deadlineColor),
                          ),
                        ],
                      ),

                    // Priority indicator
                    if (task.priority == Priority.urgent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 2.0,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emberDim,
                          borderRadius: BorderRadius.circular(4.0),
                          border: Border.all(
                            color: AppColors.ember.withValues(alpha: 0.5),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          'MENDESAK',
                          style: AppTextTheme.overline(color: AppColors.ember),
                        ),
                      )
                    else if (task.priority == Priority.important)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 2.0,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0x1AFFFFFF)
                              : const Color(0x1F000000),
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                        child: Text(
                          'PENTING',
                          style: AppTextTheme.overline(color: inkMuted),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final Widget cardContent = GlassSurface(
      variant: GlassVariant.card,
      reduceGlass: reduceGlass,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22.0),
          onTap: onTap,
          splashColor: AppColors.ember.withValues(alpha: 0.12),
          highlightColor: AppColors.ember.withValues(alpha: 0.05),
          child: cardBody,
        ),
      ),
    );

    // Dismissible with swipe gestures
    return Semantics(
      label: semanticDescription,
      container: true,
      child: Dismissible(
        key: ValueKey('task-card-${task.id}'),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            // Swipe right: toggle complete
            onToggleDone();
            return false; // Return false so card springs back while status updates
          } else if (direction == DismissDirection.endToStart) {
            // Swipe left: delete
            onDelete();
            return true; // Dismiss the card smoothly
          }
          return false;
        },
        background: _buildSwipeBackground(
          color: const Color(0xFF2E7D32).withValues(alpha: 0.85),
          alignment: Alignment.centerLeft,
          icon: PhosphorIconsRegular.checkCircle,
          label: task.isDone ? 'Batalkan' : 'Selesai',
        ),
        secondaryBackground: _buildSwipeBackground(
          color: AppColors.ember.withValues(alpha: 0.88),
          alignment: Alignment.centerRight,
          icon: PhosphorIconsRegular.trash,
          label: 'Hapus',
        ),
        child: cardContent,
      ),
    );
  }

  Widget _buildSwipeBackground({
    required Color color,
    required Alignment alignment,
    required IconData icon,
    required String label,
  }) {
    final bool isLeft = alignment == Alignment.centerLeft;
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLeft) ...[
            Icon(icon, color: Colors.white, size: 22.0),
            const SizedBox(width: 8.0),
            Text(
              label,
              style: AppTextTheme.label(color: Colors.white),
            ),
          ] else ...[
            Text(
              label,
              style: AppTextTheme.label(color: Colors.white),
            ),
            const SizedBox(width: 8.0),
            Icon(icon, color: Colors.white, size: 22.0),
          ],
        ],
      ),
    );
  }
}
