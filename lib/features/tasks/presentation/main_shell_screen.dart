import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/motion/spring_curves.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/widgets/action_hub_modal.dart';
import 'package:humint/core/widgets/add_button.dart';
import 'package:humint/core/widgets/ambient_field.dart';
import 'package:humint/core/widgets/floating_nav.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:humint/features/tasks/presentation/widgets/add_edit_task_sheet.dart';
import 'package:humint/features/voice/domain/voice_task_parser.dart';
import 'package:humint/features/voice/presentation/voice_to_task_overlay.dart';

/// Primary application shell widget.
///
/// Encapsulates:
/// - [AmbientField] subtle animated background.
/// - The active branch body via [StatefulNavigationShell].
/// - Persistent floating glass pill navigation ([FloatingNav]) for:
///   1. Hari Ini (Index 0)
///   2. Semua (Index 1)
///   3. Statistik (Index 2)
/// - Persistent floating squircle Action Hub button ([AddButton]) anchored above
///   the navigation bar across all primary destinations.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({
    super.key,
    required this.navigationShell,
    this.onAddTask,
  });

  /// The navigation shell provided by [StatefulShellRoute.indexedStack].
  final StatefulNavigationShell navigationShell;

  /// Optional override callback when "Add Task" is selected from the Action Hub.
  final VoidCallback? onAddTask;

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  bool _isActionHubOpen = false;
  bool _isActionPending = false;

  void _onDestinationSelected(int index) {
    if (_isActionHubOpen) return;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  Future<void> _openActionHub() async {
    if (_isActionHubOpen || _isActionPending || !mounted) return;
    setState(() => _isActionHubOpen = true);

    ActionHubAction? selected;
    try {
      final reduceGlass = ref.read(settingsProvider).reduceGlass;
      selected = await ActionHubModal.show(
        context,
        reduceGlass: reduceGlass,
      );
    } finally {
      if (mounted) {
        setState(() => _isActionHubOpen = false);
      } else {
        _isActionHubOpen = false;
      }
    }

    if (selected == null || !mounted) return;

    _isActionPending = true;
    try {
      switch (selected) {
        case ActionHubAction.addTask:
          final custom = widget.onAddTask;
          if (custom != null) {
            custom();
          } else {
            await AddEditTaskSheet.show(context);
          }
          break;
        case ActionHubAction.voiceToTask:
          await _runVoiceToTaskFlow();
          break;
        case ActionHubAction.focusMode:
          await context.push(AppRoutes.focus);
          break;
      }
    } finally {
      _isActionPending = false;
    }
  }

  Future<void> _runVoiceToTaskFlow() async {
    while (mounted) {
      final reduceGlass = ref.read(settingsProvider).reduceGlass;
      final transcript = await VoiceToTaskOverlay.show(
        context,
        reduceGlass: reduceGlass,
      );
      if (!mounted || transcript == null || transcript.trim().isEmpty) {
        return;
      }
      final draft = VoiceTaskParser.parse(transcript);
      final confirmation = await AddEditTaskSheet.showVoiceConfirmation(
        context,
        draft: draft,
      );
      if (!mounted || confirmation == null || !confirmation.shouldRerecord) {
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceGlass = ref.watch(settingsProvider).reduceGlass;
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // 1. Underlying shell pushed gently back in depth when Action Hub opens
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedScale(
                key: const ValueKey('main-shell-depth-push'),
                scale: _isActionHubOpen ? 0.96 : 1.0,
                duration: disableAnimations
                    ? Duration.zero
                    : _isActionHubOpen
                        ? const Duration(milliseconds: 300)
                        : const Duration(milliseconds: 240),
                curve: _isActionHubOpen
                    ? SpringCurves.standardCurve
                    : Curves.easeOutCubic,
                child: Stack(
                  children: [
                    // Ambient fluid background
                    Positioned.fill(
                      child: AmbientField(reduceGlass: reduceGlass),
                    ),

                    // Active branch screen content
                    Positioned.fill(
                      child: widget.navigationShell,
                    ),

                    // Floating glass navigation bar at bottom
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: FloatingNav(
                        selectedIndex: widget.navigationShell.currentIndex,
                        onDestinationSelected: _onDestinationSelected,
                        reduceGlass: reduceGlass,
                      ),
                    ),

                    // Subtle depth scrim as shell recedes
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: _isActionHubOpen ? 0.08 : 0.0,
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 240),
                          child: const ColoredBox(color: Colors.black),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Persistent Action Hub Button across all 3 primary destinations
          Positioned(
            right: 20.0,
            bottom: 16.0 + bottomInset + FloatingNav.height + 14.0,
            child: IgnorePointer(
              ignoring: _isActionHubOpen,
              child: ExcludeSemantics(
                excluding: _isActionHubOpen,
                child: AnimatedScale(
                  scale: _isActionHubOpen ? 0.78 : 1.0,
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: _isActionHubOpen
                      ? Curves.easeInCubic
                      : SpringCurves.snappyCurve,
                  child: AnimatedOpacity(
                    opacity: _isActionHubOpen ? 0.0 : 1.0,
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    child: AddButton(
                      key: const ValueKey('main-shell-action-hub-button'),
                      onTap: _openActionHub,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
