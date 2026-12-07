import 'package:go_router/go_router.dart';
import 'package:humint/features/catalog/presentation/catalog_screen.dart';
import 'package:humint/features/focus/presentation/focus_screen.dart';
import 'package:humint/features/onboarding/presentation/onboarding_screen.dart';
import 'package:humint/features/settings/presentation/settings_screen.dart';
import 'package:humint/features/stats/presentation/stats_screen.dart';
import 'package:humint/features/subjects/presentation/subjects_screen.dart';
import 'package:humint/features/tasks/presentation/all_tasks_screen.dart';
import 'package:humint/features/tasks/presentation/main_shell_screen.dart';
import 'package:humint/features/tasks/presentation/task_detail_screen.dart';
import 'package:humint/features/tasks/presentation/tasks_screen.dart';

/// Central route names for deep linking and navigation.
abstract final class AppRoutes {
  static const home = '/';
  static const allTasks = '/all';
  static const stats = '/stats';
  static const focus = '/focus';
  static const onboarding = '/onboarding';
  static const taskDetail = '/task/:id';
  static const subjects = '/subjects';
  static const settings = '/settings';
  static const catalog = '/catalog';
}

/// Creates application router.
GoRouter createAppRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) {
      final uri = state.uri;
      if (uri.scheme == 'humint') {
        if (uri.host == 'task' && uri.pathSegments.isNotEmpty) {
          return '/task/${uri.pathSegments.first}';
        }
        if (uri.host == 'focus') {
          return AppRoutes.focus;
        }
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      // ── Persistent Navigation Shell (Hari Ini, Semua, Statistik) ─────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const TasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.allTasks,
                builder: (context, state) => const AllTasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.stats,
                builder: (context, state) => const StatsScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Full-Screen Routes ────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.focus,
        builder: (context, state) => const FocusScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.taskDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return TaskDetailScreen(taskId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.subjects,
        builder: (context, state) => const SubjectsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.catalog,
        builder: (context, state) => const CatalogScreen(),
      ),
    ],
  );
}

/// The default application router singleton.
final appRouter = createAppRouter();
