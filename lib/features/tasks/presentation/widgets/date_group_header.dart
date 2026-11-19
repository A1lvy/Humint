import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Section header for task lists grouped by deadline buckets:
/// TERLAMBAT, HARI INI, BESOK, MINGGU INI, NANTI, TANPA TENGGAT, SELESAI.
///
/// Follows the established typography system (11px semibold uppercase, tracking +7%).
class DateGroupHeader extends StatelessWidget {
  const DateGroupHeader({
    super.key,
    required this.label,
    this.count,
    this.isOverdue = false,
    this.isCollapsible = false,
    this.isCollapsed = false,
    this.onToggleCollapse,
  });

  /// The group label (e.g. TERLAMBAT, HARI INI, BESOK, MINGGU INI, NANTI, TANPA TENGGAT, SELESAI).
  final String label;

  /// Optional task count displayed in tabular Geist Mono.
  final int? count;

  /// If true, highlights the header with [AppColors.ember] (used for TERLAMBAT).
  final bool isOverdue;

  /// Whether this group can be collapsed/expanded (typically used for SELESAI).
  final bool isCollapsible;

  /// Collapsed state if [isCollapsible] is true.
  final bool isCollapsed;

  /// Callback when the collapse toggle is tapped.
  final VoidCallback? onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final Color headerColor = isOverdue ? AppColors.ember : inkMuted;

    Widget content = Padding(
      padding:
          const EdgeInsets.only(top: 24.0, bottom: 8.0, left: 4.0, right: 4.0),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: AppTextTheme.overline(color: headerColor),
          ),
          if (count != null) ...[
            const SizedBox(width: 6.0),
            Text(
              '$count',
              style: AppTextTheme.meta(color: headerColor),
            ),
          ],
          const Spacer(),
          if (isCollapsible)
            Icon(
              isCollapsed
                  ? PhosphorIconsRegular.caretDown
                  : PhosphorIconsRegular.caretUp,
              size: 14.0,
              color: headerColor,
            ),
        ],
      ),
    );

    if (isCollapsible && onToggleCollapse != null) {
      return InkWell(
        onTap: onToggleCollapse,
        borderRadius: BorderRadius.circular(8.0),
        child: content,
      );
    }

    return content;
  }
}
