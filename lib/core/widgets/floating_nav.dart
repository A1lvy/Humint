import 'dart:math' as math;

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
/// Features an Apple Liquid Glass indicator pill that stretches organically
/// mid-travel and settles with a subtle spring overshoot on arrival.
class FloatingNav extends StatefulWidget {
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
  State<FloatingNav> createState() => _FloatingNavState();
}

class _FloatingNavState extends State<FloatingNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;

  @override
  void initState() {
    super.initState();
    final initial = widget.selectedIndex
        .clamp(0, FloatingNav.defaultItems.length - 1)
        .toDouble();
    _fromIndex = initial;
    _toIndex = initial;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(FloatingNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = widget.selectedIndex
        .clamp(0, FloatingNav.defaultItems.length - 1)
        .toDouble();
    if ((nextIndex - _toIndex).abs() > 0.001) {
      _fromIndex = _currentCenterIndex();
      _toIndex = nextIndex;
      final disableAnimations =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (disableAnimations) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  double _currentCenterIndex() {
    final rawT = _controller.value.clamp(0.0, 1.0);
    if (rawT >= 1.0 || (_toIndex - _fromIndex).abs() < 0.001) {
      return _toIndex;
    }
    final leadT =
        const Interval(0.0, 0.72, curve: Curves.easeOutCubic).transform(rawT);
    final rawTrail =
        const Interval(0.14, 1.0, curve: Curves.easeOutBack).transform(rawT);
    final trailT =
        rawTrail > 1.0 ? 1.0 + (rawTrail - 1.0) * 0.35 : rawTrail;
    final centerT = (leadT + trailT) * 0.5;
    return _fromIndex + (_toIndex - _fromIndex) * centerT;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final int safeIndex =
        widget.selectedIndex.clamp(0, FloatingNav.defaultItems.length - 1);

    return Padding(
      padding: EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 16.0 + bottomInset),
      child: GlassSurface(
        variant: GlassVariant.nav,
        height: FloatingNav.height,
        borderRadius: BorderRadius.circular(999.0),
        reduceGlass: widget.reduceGlass,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double itemWidth =
                constraints.maxWidth / FloatingNav.defaultItems.length;
            final double basePillWidth = math.max(0.0, itemWidth - 8.0);
            const double basePillHeight = FloatingNav.height - 8.0;

            return Stack(
              children: [
                // Fluid Apple Liquid Glass indicator pill
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final double rawT = _controller.value.clamp(0.0, 1.0);
                    final bool isTraveling = !disableAnimations &&
                        (_toIndex - _fromIndex).abs() >= 0.001 &&
                        rawT < 1.0;

                    final double fromLeft = _fromIndex * itemWidth + 4.0;
                    final double toLeft = _toIndex * itemWidth + 4.0;

                    final double pillLeft;
                    final double pillWidth;
                    final double stretchIntensity;

                    if (!isTraveling) {
                      pillLeft = toLeft;
                      pillWidth = basePillWidth;
                      stretchIntensity = 0.0;
                    } else {
                      final bool movingRight = _toIndex > _fromIndex;
                      final double leadT =
                          const Interval(0.0, 0.72, curve: Curves.easeOutCubic)
                              .transform(rawT);
                      final double rawTrail =
                          const Interval(0.14, 1.0, curve: Curves.easeOutBack)
                              .transform(rawT);
                      final double trailT = rawTrail > 1.0
                          ? 1.0 + (rawTrail - 1.0) * 0.35
                          : rawTrail;

                      final double rawLeft;
                      final double rawRight;
                      if (movingRight) {
                        rawRight = (fromLeft + basePillWidth) +
                            ((toLeft + basePillWidth) -
                                    (fromLeft + basePillWidth)) *
                                leadT;
                        rawLeft = fromLeft + (toLeft - fromLeft) * trailT;
                      } else {
                        rawLeft = fromLeft + (toLeft - fromLeft) * leadT;
                        rawRight = (fromLeft + basePillWidth) +
                            ((toLeft + basePillWidth) -
                                    (fromLeft + basePillWidth)) *
                                trailT;
                      }

                      final double maxRight =
                          math.max(2.0, constraints.maxWidth - 2.0);
                      final double clampedLeft = rawLeft.clamp(
                        2.0,
                        math.max(2.0, maxRight - basePillWidth * 0.90),
                      );
                      final double clampedRight = rawRight.clamp(
                        math.min(maxRight, clampedLeft + basePillWidth * 0.90),
                        maxRight,
                      );

                      pillLeft = clampedLeft;
                      pillWidth = math.max(0.0, clampedRight - clampedLeft);
                      stretchIntensity = math.sin(rawT * math.pi).clamp(0.0, 1.0);
                    }

                    final double squeeze = 1.5 * stretchIntensity;
                    final double pillHeight = basePillHeight - squeeze;
                    final double pillTop = 4.0 + squeeze * 0.5;
                    final double sheenBoost = stretchIntensity * 0.08;

                    return Positioned(
                      left: pillLeft,
                      top: pillTop,
                      width: pillWidth,
                      height: pillHeight,
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: Container(
                            key: const ValueKey('floating-nav-liquid-pill'),
                            decoration: widget.reduceGlass
                                ? BoxDecoration(
                                    color: isDark
                                        ? const Color(0x30FFFFFF)
                                        : const Color(0xCCFFFFFF),
                                    borderRadius: BorderRadius.circular(999.0),
                                    border: Border.all(
                                      color: isDark
                                          ? const Color(0x38FFFFFF)
                                          : const Color(0x33000000),
                                      width: 1.0,
                                    ),
                                  )
                                : BoxDecoration(
                                    borderRadius: BorderRadius.circular(999.0),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: isDark
                                          ? [
                                              Colors.white.withValues(
                                                alpha: 0.24 + sheenBoost,
                                              ),
                                              Colors.white.withValues(
                                                alpha: 0.13 + sheenBoost * 0.5,
                                              ),
                                            ]
                                          : [
                                              Colors.white.withValues(
                                                alpha: (0.72 + sheenBoost)
                                                    .clamp(0.0, 0.92),
                                              ),
                                              Colors.white.withValues(
                                                alpha: (0.48 + sheenBoost * 0.5)
                                                    .clamp(0.0, 0.80),
                                              ),
                                            ],
                                    ),
                                    border: Border.all(
                                      color: isDark
                                          ? const Color(0x4DFFFFFF)
                                          : const Color(0xCCFFFFFF),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isDark
                                            ? const Color(0x2E000000)
                                            : const Color(0x16000000),
                                        blurRadius: 12.0 + 4.0 * stretchIntensity,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Nav item buttons
                Row(
                  children: List.generate(
                    FloatingNav.defaultItems.length,
                    (index) {
                      final item = FloatingNav.defaultItems[index];
                      final bool isSelected = index == safeIndex;

                      return Expanded(
                        child: Semantics(
                          label: item.label,
                          selected: isSelected,
                          button: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (index != safeIndex) {
                                HapticFeedback.selectionClick();
                                widget.onDestinationSelected(index);
                              }
                            },
                            child: SizedBox(
                              height: FloatingNav.height,
                              child: AnimatedScale(
                                scale: isSelected ? 1.06 : 0.96,
                                duration: disableAnimations
                                    ? Duration.zero
                                    : const Duration(milliseconds: 240),
                                curve: SpringCurves.snappyCurve,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isSelected
                                          ? item.selectedIcon
                                          : item.icon,
                                      size: 22.0,
                                      color: isSelected ? ink : inkMuted,
                                    ),
                                    const SizedBox(height: 3.0),
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextTheme.overline(
                                        color: isSelected ? ink : inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
