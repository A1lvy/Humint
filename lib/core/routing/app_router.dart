import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/features/catalog/presentation/catalog_screen.dart';
import 'package:humint/features/onboarding/presentation/onboarding_screen.dart';
import 'package:humint/features/settings/presentation/settings_screen.dart';
import 'package:humint/features/stats/presentation/stats_screen.dart';
import 'package:humint/features/subjects/presentation/subjects_screen.dart';
import 'package:humint/features/tasks/presentation/tasks_screen.dart';

/// Central route names for deep linking and navigation.
abstract final class AppRoutes {
  static const home = '/';
  static const onboarding = '/onboarding';
  static const taskDetail = '/task/:id';
  static const subjects = '/subjects';
  static const stats = '/stats';
  static const settings = '/settings';
  static const catalog = '/catalog';
}

/// The main application router.
/// Supports deep linking via scheme humint://task/:id.
final appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const TasksScreen(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.taskDetail,
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return Scaffold(
          body: Center(child: Text('Detail tugas: $id')),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.subjects,
      builder: (context, state) => const SubjectsScreen(),
    ),
    GoRoute(
      path: AppRoutes.stats,
      builder: (context, state) => const StatsScreen(),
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
