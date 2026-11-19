import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/widgets/add_button.dart';
import 'package:humint/core/widgets/ambient_field.dart';
import 'package:humint/core/widgets/floating_nav.dart';
import 'package:humint/features/tasks/presentation/widgets/add_edit_task_sheet.dart';

/// Primary application shell widget.
///
/// Encapsulates:
/// - [AmbientField] subtle animated background.
/// - The active branch body via [StatefulNavigationShell].
/// - Persistent floating glass pill navigation ([FloatingNav]) for:
///   1. Hari Ini (Index 0)
///   2. Semua (Index 1)
///   3. Statistik (Index 2)
/// - Floating circular ember [AddButton] anchored above the navigation bar.
class MainShellScreen extends StatelessWidget {
  const MainShellScreen({
    super.key,
    required this.navigationShell,
    this.onAddTask,
  });

  /// The navigation shell provided by [StatefulShellRoute.indexedStack].
  final StatefulNavigationShell navigationShell;

  /// Callback when the floating add button is tapped.
  /// Wired to open the Add/Edit Task Bottom Sheet in Milestone 3.2.
  final VoidCallback? onAddTask;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // 1. Ambient fluid background
          const Positioned.fill(
            child: AmbientField(),
          ),

          // 2. Active branch screen content
          Positioned.fill(
            child: navigationShell,
          ),

          // 3. Floating Add Button (anchored at bottom-right above nav bar)
          Positioned(
            right: 20.0,
            bottom: 96.0,
            child: AddButton(
              onTap: onAddTask ?? () => AddEditTaskSheet.show(context),
              heroTag: 'add-task-button',
            ),
          ),

          // 4. Floating glass navigation bar at bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingNav(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onDestinationSelected,
            ),
          ),
        ],
      ),
    );
  }
}
