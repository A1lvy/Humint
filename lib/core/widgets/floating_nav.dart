import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:humint/core/motion/spring_curves.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Single item descriptor for [FloatingNav].
@immutable
class FloatingNavItem {
  const FloatingNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Floating glass pill navigation bar for the 3 primary screens:
/// - Hari ini (Today)
/// - Semua (All Tasks)
/// - Statistik (Statistics)
///
/// Height: 64dp, pill radius (999), real blur (sigma 20) via [GlassSurface].
/// Features a sliding spring-physics pill indicator.
class FloatingNav extends StatelessWidget {
  const FloatingNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.reduceGlass = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool reduceGlass;

  static const double height = 64.0;

  static const List<FloatingNavItem> defaultItems = [
    FloatingNavItem(
      label: 'Hari ini',
      icon: PhosphorIconsRegular.calendarCheck,
      selectedIcon: PhosphorIconsFill.calendarCheck,
    ),
    FloatingNavItem(
      label: 'Semua',
      icon: PhosphorIconsRegular.listChecks,
      selectedIcon: PhosphorIconsFill.listChecks,
    ),
    FloatingNavItem(
      label: 'Statistik',
      icon: PhosphorIconsRegular.chartBar,
      selectedIcon: PhosphorIconsFill.chartBar,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    return Padding(
      padding: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 20.0),
      child: GlassSurface(
        variant: GlassVariant.nav,
        height: height,
        borderRadius: BorderRadius.circular(999.0),
        reduceGlass: reduceGlass,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double itemWidth = constraints.maxWidth / defaultItems.length;

            return Stack(
              children: [
                // Sliding glass pill indicator
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: SpringCurves.snappyCurve,
                  left: selectedIndex * itemWidth + 4.0,
                  top: 4.0,
                  width: itemWidth - 8.0,
                  height: height - 8.0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0x2EFFFFFF)
                          : const Color(0x8AFFFFFF),
                      borderRadius: BorderRadius.circular(999.0),
                      border: Border.all(
                        color: isDark
                            ? const Color(0x33FFFFFF)
                            : const Color(0x4D000000),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? const Color(0x28000000)
                              : const Color(0x14000000),
                          blurRadius: 10.0,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),

                // Nav item buttons
                Row(
                  children: List.generate(defaultItems.length, (index) {
                    final item = defaultItems[index];
                    final bool isSelected = index == selectedIndex;

                    return Expanded(
                      child: Semantics(
                        label: item.label,
                        selected: isSelected,
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (index != selectedIndex) {
                              HapticFeedback.selectionClick();
                              onDestinationSelected(index);
                            }
                          },
                          child: SizedBox(
                            height: height,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isSelected ? item.selectedIcon : item.icon,
                                  size: 22.0,
                                  color: isSelected ? ink : inkMuted,
                                ),
                                const SizedBox(height: 3.0),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  style: AppTextTheme.overline(
                                    color: isSelected ? ink : inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
