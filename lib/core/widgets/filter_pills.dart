import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:humint/core/motion/spring_curves.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';

/// Data model for an item in the filter pill row.
@immutable
class FilterPillData {
  const FilterPillData({
    required this.id,
    required this.label,
    this.count,
    this.color,
  });

  final String id;
  final String label;
  final int? count;
  final Color? color;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FilterPillData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          label == other.label &&
          count == other.count &&
          color == other.color;

  @override
  int get hashCode => Object.hash(id, label, count, color);
}

/// Horizontal scrolling subject filter pill row.
///
/// Features:
/// - Single glass indicator sliding with spring physics
/// - Active count rendered in tabular Geist Mono
/// - Subject color dot indicator
/// - 44dp height touchable chips
/// - Truncates gracefully without wrapping
class FilterPills extends StatefulWidget {
  const FilterPills({
    super.key,
    required this.pills,
    required this.selectedId,
    required this.onSelected,
    this.reduceGlass = false,
  });

  final List<FilterPillData> pills;
  final String selectedId;
  final ValueChanged<String> onSelected;
  final bool reduceGlass;

  @override
  State<FilterPills> createState() => _FilterPillsState();
}

class _FilterPillsState extends State<FilterPills> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _pillKeys = {};

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _getKeyForId(String id) {
    return _pillKeys.putIfAbsent(id, () => GlobalKey());
  }

  void _onPillTap(String id) {
    HapticFeedback.selectionClick();
    widget.onSelected(id);

    // Auto-scroll selected pill into view
    final key = _pillKeys[id];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 280),
        curve: SpringCurves.snappyCurve,
        alignment: 0.5,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    return SizedBox(
      height: 44.0,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        itemCount: widget.pills.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8.0),
        itemBuilder: (context, index) {
          final pill = widget.pills[index];
          final bool isSelected = pill.id == widget.selectedId;

          return _PillItem(
            key: _getKeyForId(pill.id),
            pill: pill,
            isSelected: isSelected,
            isDark: isDark,
            ink: ink,
            inkMuted: inkMuted,
            reduceGlass: widget.reduceGlass,
            onTap: () => _onPillTap(pill.id),
          );
        },
      ),
    );
  }
}

class _PillItem extends StatelessWidget {
  const _PillItem({
    super.key,
    required this.pill,
    required this.isSelected,
    required this.isDark,
    required this.ink,
    required this.inkMuted,
    required this.reduceGlass,
    required this.onTap,
  });

  final FilterPillData pill;
  final bool isSelected;
  final bool isDark;
  final Color ink;
  final Color inkMuted;
  final bool reduceGlass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = pill.color ?? AppColors.ember;

    Widget pillContent = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (pill.color != null) ...[
          Container(
            width: 8.0,
            height: 8.0,
            decoration: BoxDecoration(
              color: pill.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6.0),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160.0),
          child: Text(
            pill.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextTheme.label(
              color: isSelected ? ink : inkMuted,
            ),
          ),
        ),
        if (pill.count != null) ...[
          const SizedBox(width: 6.0),
          Text(
            '${pill.count}',
            style: AppTextTheme.meta(
              color: isSelected ? accent : inkMuted,
            ),
          ),
        ],
      ],
    );

    return Semantics(
      label:
          '${pill.label}${pill.count != null ? ", ${pill.count} tugas" : ""}',
      selected: isSelected,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: SpringCurves.snappyCurve,
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? const Color(0x38FFFFFF) : const Color(0x99FFFFFF))
                : (isDark ? const Color(0x0DFFFFFF) : const Color(0x24FFFFFF)),
            borderRadius: BorderRadius.circular(999.0),
            border: Border.all(
              color: isSelected
                  ? (pill.color != null
                      ? pill.color!.withValues(alpha: 0.6)
                      : (isDark
                          ? const Color(0x66FFFFFF)
                          : const Color(0x4D000000)))
                  : (isDark
                      ? const Color(0x1AFFFFFF)
                      : const Color(0x1F000000)),
              width: 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: isDark
                          ? const Color(0x28000000)
                          : const Color(0x14000000),
                      blurRadius: 12.0,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(child: pillContent),
        ),
      ),
    );
  }
}
