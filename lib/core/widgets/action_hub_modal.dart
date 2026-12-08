import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/motion/spring_curves.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Actions available inside Humint's global Action Hub modal.
enum ActionHubAction {
  addTask,
  voiceToTask,
  focusMode,
}

/// Airy Liquid Glass Action Hub overlay inspired by iOS Focus and macOS
/// Spotlight / Mission Control transitions.
///
/// Floats directly over a single tuned full-screen blurred backdrop with a
/// top-anchored header, sleek center-floating glass pills, and zero close `X`
/// buttons.
class ActionHubModal extends ConsumerStatefulWidget {
  const ActionHubModal({
    super.key,
    this.reduceGlass = false,
    this.animation = const AlwaysStoppedAnimation<double>(1.0),
  });

  final bool reduceGlass;
  final Animation<double> animation;

  /// Presents the Action Hub modal with blurred atmospheric backdrop and
  /// macOS-inspired spring reveal. Returns the selected [ActionHubAction],
  /// or `null` if dismissed.
  static Future<ActionHubAction?> show(
    BuildContext context, {
    bool reduceGlass = false,
  }) {
    return showGeneralDialog<ActionHubAction>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close Quick Actions',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (dialogContext, animation, _, __) {
        return ActionHubModal(
          reduceGlass: reduceGlass,
          animation: animation,
        );
      },
    );
  }

  @override
  ConsumerState<ActionHubModal> createState() => _ActionHubModalState();
}

class _ActionHubModalState extends ConsumerState<ActionHubModal> {
  static const Color _activeSageInk = Color(0xFF2B6E52);
  static final ImageFilter _steadyBlurFilter =
      ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0);

  bool _closed = false;

  void _select(ActionHubAction action) {
    if (_closed) return;
    _closed = true;
    HapticFeedback.selectionClick();
    Navigator.of(context).pop(action);
  }

  void _dismiss() {
    if (_closed) return;
    _closed = true;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
  }

  double _forwardProgress(
    double t,
    double begin,
    double end,
    Curve curve,
    bool disableAnimations,
  ) {
    if (disableAnimations) return t > 0.0 ? 1.0 : 0.0;
    return Interval(begin, end, curve: curve).transform(t);
  }

  Widget _buildAnimatedSection({
    required double progress,
    required double offsetX,
    required double offsetY,
    required double beginScale,
    required bool disableAnimations,
    required Widget child,
  }) {
    final double clamped = progress.clamp(0.0, 1.0);
    if (disableAnimations) {
      return Opacity(opacity: clamped, child: child);
    }
    final double remaining = 1.0 - clamped;
    final double scale = beginScale + (1.0 - beginScale) * clamped;
    return Opacity(
      opacity: clamped,
      child: Transform.translate(
        offset: Offset(offsetX * remaining, offsetY * remaining),
        child: Transform.scale(
          scale: scale,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool useBlur = !widget.reduceGlass && !disableAnimations;
    final activeFocusSession = ref.watch(activeFocusSessionProvider).valueOrNull;
    final bool isFocusActive = activeFocusSession != null;
    final double maxPillWidth = math.min(
      336.0,
      math.max(240.0, MediaQuery.sizeOf(context).width * 0.86),
    );

    final Widget scrimLayer = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [
                  Color(0x7D06090D),
                  Color(0xBA06090D),
                ]
              : const [
                  Color(0x9E0B0F14),
                  Color(0xC20B0F14),
                ],
        ),
      ),
      child: const SizedBox.expand(),
    );

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _closed = true;
        }
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): _dismiss,
        },
        child: FocusScope(
          autofocus: true,
          child: Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                // 1. Steady-sigma blurred atmospheric backdrop (faded via Opacity for 60fps).
                Positioned.fill(
                  child: RepaintBoundary(
                    child: GestureDetector(
                      key: const ValueKey('action-hub-backdrop'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _dismiss,
                      child: AnimatedBuilder(
                        animation: widget.animation,
                        builder: (context, _) {
                          final double t = widget.animation.value;
                          final bool isReversing =
                              widget.animation.status ==
                                  AnimationStatus.reverse ||
                              widget.animation.status ==
                                  AnimationStatus.dismissed;
                          final double backdropT = disableAnimations
                              ? (t > 0.0 ? 1.0 : 0.0)
                              : isReversing
                                  ? Curves.easeInCubic.transform(t)
                                  : Curves.easeOutCubic.transform(
                                      (t / 0.72).clamp(0.0, 1.0),
                                    );
                          final double clampedOpacity =
                              backdropT.clamp(0.0, 1.0);
                          if (clampedOpacity <= 0.01) {
                            return const SizedBox.expand();
                          }

                          final Widget backdrop = useBlur
                              ? BackdropFilter(
                                  filter: _steadyBlurFilter,
                                  child: scrimLayer,
                                )
                              : scrimLayer;

                          return Opacity(
                            opacity: clampedOpacity,
                            child: backdrop,
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // 2. Top-anchored floating header + separately centered sleek glass pills.
                Positioned.fill(
                  child: SafeArea(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _dismiss,
                      child: SizedBox.expand(
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: widget.animation,
                            builder: (context, _) {
                              final double t = widget.animation.value;
                              final bool isReversing =
                                  widget.animation.status ==
                                      AnimationStatus.reverse ||
                                  widget.animation.status ==
                                      AnimationStatus.dismissed;

                              final double headerProgress;
                              final double firstPillProgress;
                              final double secondPillProgress;
                              final double thirdPillProgress;
                              if (isReversing) {
                                final double exitT = disableAnimations
                                    ? (t > 0.0 ? 1.0 : 0.0)
                                    : Curves.easeInCubic.transform(t);
                                headerProgress = exitT;
                                firstPillProgress = exitT;
                                secondPillProgress = exitT;
                                thirdPillProgress = exitT;
                              } else {
                                headerProgress = _forwardProgress(
                                  t,
                                  0.0,
                                  0.68,
                                  SpringCurves.snappyCurve,
                                  disableAnimations,
                                );
                                firstPillProgress = _forwardProgress(
                                  t,
                                  0.05,
                                  0.82,
                                  SpringCurves.standardCurve,
                                  disableAnimations,
                                );
                                secondPillProgress = _forwardProgress(
                                  t,
                                  0.10,
                                  0.90,
                                  SpringCurves.standardCurve,
                                  disableAnimations,
                                );
                                thirdPillProgress = _forwardProgress(
                                  t,
                                  0.15,
                                  0.98,
                                  SpringCurves.standardCurve,
                                  disableAnimations,
                                );
                              }

                              return Stack(
                                children: [
                                  // Top-anchored floating header (outside any glass container)
                                  Positioned(
                                    top: 22.0,
                                    left: 24.0,
                                    right: 24.0,
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      child: _buildAnimatedSection(
                                        progress: headerProgress,
                                        offsetX: 0.0,
                                        offsetY: isReversing ? -4.0 : -8.0,
                                        beginScale: isReversing ? 0.96 : 0.95,
                                        disableAnimations: disableAnimations,
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {},
                                          child: const _FloatingHubHeader(
                                            key: ValueKey('action-hub-header'),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Center-floating sleek Apple-style glass pills
                                  Positioned.fill(
                                    child: Center(
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.fromLTRB(
                                          24.0,
                                          108.0,
                                          24.0,
                                          32.0,
                                        ),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: maxPillWidth,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              _buildAnimatedSection(
                                                progress: firstPillProgress,
                                                offsetX:
                                                    isReversing ? 10.0 : 14.0,
                                                offsetY:
                                                    isReversing ? 12.0 : 18.0,
                                                beginScale:
                                                    isReversing ? 0.92 : 0.90,
                                                disableAnimations:
                                                    disableAnimations,
                                                child: _GlassActionPill(
                                                  key: const ValueKey(
                                                    'action-hub-add-task',
                                                  ),
                                                  title: 'Add Task',
                                                  subtitle:
                                                      'Create a task or reminder',
                                                  icon:
                                                      PhosphorIconsFill.notePencil,
                                                  isDark: isDark,
                                                  reduceGlass:
                                                      widget.reduceGlass ||
                                                      disableAnimations,
                                                  isActive: false,
                                                  activeAccentColor:
                                                      AppColors.ember,
                                                  onTap: () => _select(
                                                    ActionHubAction.addTask,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 12.0),
                                              _buildAnimatedSection(
                                                progress: secondPillProgress,
                                                offsetX:
                                                    isReversing ? 11.0 : 16.0,
                                                offsetY:
                                                    isReversing ? 15.0 : 22.0,
                                                beginScale:
                                                    isReversing ? 0.92 : 0.90,
                                                disableAnimations:
                                                    disableAnimations,
                                                child: _GlassActionPill(
                                                  key: const ValueKey(
                                                    'action-hub-voice-to-task',
                                                  ),
                                                  title: 'Voice to Task',
                                                  subtitle:
                                                      'Speak to create a task',
                                                  icon:
                                                      PhosphorIconsFill.microphone,
                                                  isDark: isDark,
                                                  reduceGlass:
                                                      widget.reduceGlass ||
                                                      disableAnimations,
                                                  isActive: false,
                                                  activeAccentColor:
                                                      AppColors.ember,
                                                  onTap: () => _select(
                                                    ActionHubAction.voiceToTask,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 12.0),
                                              _buildAnimatedSection(
                                                progress: thirdPillProgress,
                                                offsetX:
                                                    isReversing ? 12.0 : 18.0,
                                                offsetY:
                                                    isReversing ? 18.0 : 26.0,
                                                beginScale:
                                                    isReversing ? 0.92 : 0.90,
                                                disableAnimations:
                                                    disableAnimations,
                                                child: _GlassActionPill(
                                                  key: const ValueKey(
                                                    'action-hub-focus-mode',
                                                  ),
                                                  surfaceKey: isFocusActive
                                                      ? const ValueKey(
                                                          'action-hub-focus-mode-active',
                                                        )
                                                      : null,
                                                  title: 'Focus Mode',
                                                  subtitle: isFocusActive
                                                      ? 'Active'
                                                      : 'Stay focused on your priorities',
                                                  icon: PhosphorIconsFill.brain,
                                                  isDark: isDark,
                                                  reduceGlass:
                                                      widget.reduceGlass ||
                                                      disableAnimations,
                                                  isActive: isFocusActive,
                                                  activeAccentColor:
                                                      _activeSageInk,
                                                  onTap: () => _select(
                                                    ActionHubAction.focusMode,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingHubHeader extends StatelessWidget {
  const _FloatingHubHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Quick Actions',
          textAlign: TextAlign.center,
          style: AppTextTheme.title(color: Colors.white).copyWith(
            fontSize: 25.0,
            height: 31.0 / 25.0,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.45,
            shadows: const [
              Shadow(
                color: Color(0x40000000),
                blurRadius: 12.0,
                offset: Offset(0.0, 2.0),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          'What would you like to do?',
          textAlign: TextAlign.center,
          style: AppTextTheme.body(color: const Color(0xE6FFFFFF)).copyWith(
            fontSize: 14.0,
            height: 19.0 / 14.0,
            letterSpacing: -0.1,
            shadows: const [
              Shadow(
                color: Color(0x33000000),
                blurRadius: 8.0,
                offset: Offset(0.0, 1.0),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlassActionPill extends StatefulWidget {
  const _GlassActionPill({
    super.key,
    this.surfaceKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isDark,
    required this.reduceGlass,
    required this.isActive,
    required this.activeAccentColor,
    required this.onTap,
  });

  final Key? surfaceKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isDark;
  final bool reduceGlass;
  final bool isActive;
  final Color activeAccentColor;
  final VoidCallback onTap;

  @override
  State<_GlassActionPill> createState() => _GlassActionPillState();
}

class _GlassActionPillState extends State<_GlassActionPill> {
  static const Color _activeSurfaceColor = Color(0xF5F8FAFC);

  bool _isPressed = false;
  bool _isFocused = false;

  void _setPressed(bool pressed) {
    if (_isPressed == pressed) return;
    setState(() => _isPressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius pillRadius = BorderRadius.circular(999.0);
    final bool isActive = widget.isActive;
    final bool disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final Color iconColor =
        isActive ? widget.activeAccentColor : Colors.white;
    final Color titleColor = isActive ? AppColors.inkLight : Colors.white;
    final Color subtitleColor =
        isActive ? widget.activeAccentColor : const Color(0xD4FFFFFF);
    final Color trailingColor =
        isActive ? const Color(0x7A101418) : const Color(0x88FFFFFF);

    final List<Color> rimColors = _isFocused
        ? const [
            Color(0xFFFFFFFF),
            Color(0xCCFFFFFF),
            Color(0xAAFFFFFF),
          ]
        : isActive
            ? const [
                Color(0xFFFFFFFF),
                Color(0xB8FFFFFF),
                Color(0x66FFFFFF),
              ]
            : const [
                Color(0x70FFFFFF),
                Color(0x28FFFFFF),
                Color(0x14FFFFFF),
              ];

    final BoxDecoration innerDecoration = isActive
        ? BoxDecoration(
            color: _activeSurfaceColor,
            borderRadius: pillRadius,
          )
        : widget.reduceGlass
            ? BoxDecoration(
                color: const Color(0xEB1D2430),
                borderRadius: pillRadius,
              )
            : BoxDecoration(
                borderRadius: pillRadius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: widget.isDark
                      ? const [
                          Color(0x82252F3E),
                          Color(0x69171E28),
                        ]
                      : const [
                          Color(0x8E1C2430),
                          Color(0x73141B24),
                        ],
                ),
              );

    return Semantics(
      button: true,
      selected: isActive,
      label: '${widget.title}, ${widget.subtitle}',
      child: FocusableActionDetector(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        onShowFocusHighlight: (focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: () {
            _setPressed(false);
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _isPressed ? 0.965 : 1.0,
            duration: disableAnimations
                ? Duration.zero
                : _isPressed
                    ? const Duration(milliseconds: 110)
                    : const Duration(milliseconds: 220),
            curve: _isPressed ? Curves.easeOut : SpringCurves.snappyCurve,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: pillRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: const [0.0, 0.55, 1.0],
                  colors: rimColors,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isActive
                        ? const Color(0x3D000000)
                        : const Color(0x2E000000),
                    blurRadius: isActive ? 22.0 : 18.0,
                    offset: Offset(0.0, isActive ? 9.0 : 7.0),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(_isFocused ? 2.0 : 1.0),
                child: ClipRRect(
                  borderRadius: pillRadius,
                  child: Container(
                    key: widget.surfaceKey,
                    constraints: const BoxConstraints(minHeight: 62.0),
                    decoration: innerDecoration,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18.0,
                      vertical: 11.0,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 30.0,
                          child: Center(
                            child: Icon(
                              widget.icon,
                              size: 21.0,
                              color: iconColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: AppTextTheme.taskTitle(color: titleColor)
                                    .copyWith(
                                  fontSize: 15.5,
                                  height: 20.0 / 15.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                widget.subtitle,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: AppTextTheme.label(color: subtitleColor)
                                    .copyWith(
                                  fontSize: 12.5,
                                  height: 16.0 / 12.5,
                                  fontWeight: isActive
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10.0),
                        SizedBox(
                          width: 30.0,
                          child: Center(
                            child: Icon(
                              PhosphorIconsRegular.caretRight,
                              size: 14.0,
                              color: trailingColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
