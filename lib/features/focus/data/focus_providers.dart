import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/features/focus/data/focus_controller.dart';
import 'package:humint/features/focus/data/focus_platform_bridge.dart';
import 'package:humint/features/focus/data/local_focus_repository.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_repository.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/focus/domain/focus_session.dart';
import 'package:humint/features/settings/data/settings_provider.dart';

/// Provider for [FocusRepository] backed by Drift SQLite.
final focusRepositoryProvider = Provider<FocusRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return LocalFocusRepository(db);
});

/// Provider for [FocusPlatformBridge] communicating with Android/iOS native APIs.
final focusPlatformBridgeProvider = Provider<FocusPlatformBridge>((ref) {
  return const MethodChannelFocusPlatformBridge();
});

/// Stream provider for all non-deleted Focus Mode schedules.
final focusSchedulesProvider = StreamProvider<List<FocusSchedule>>((ref) {
  final repo = ref.watch(focusRepositoryProvider);
  return repo.watchSchedules();
});

/// Stream provider for all global blocked/exception app rules.
final focusAppRulesProvider = StreamProvider<List<FocusAppRule>>((ref) {
  final repo = ref.watch(focusRepositoryProvider);
  return repo.watchAppRules();
});

/// Stream provider for the currently active Focus Mode session (or null).
final activeFocusSessionProvider = StreamProvider<FocusSession?>((ref) {
  final repo = ref.watch(focusRepositoryProvider);
  return repo.watchActiveSession();
});

/// Stream provider for recent completed/cancelled Focus Mode sessions.
final recentFocusSessionsProvider = StreamProvider<List<FocusSession>>((ref) {
  final repo = ref.watch(focusRepositoryProvider);
  return repo.watchRecentSessions();
});

/// StateNotifier provider for [FocusController].
final focusControllerProvider =
    StateNotifierProvider<FocusController, FocusControllerState>((ref) {
  final repo = ref.watch(focusRepositoryProvider);
  final bridge = ref.watch(focusPlatformBridgeProvider);
  final notifications = ref.watch(notificationServiceProvider);
  final controller = FocusController(
    repository: repo,
    bridge: bridge,
    notifications: notifications,
    focusNotificationsEnabledProvider: () =>
        ref.read(settingsProvider).focusNotificationsEnabled,
    ensurePreferencesReady: () => ref.read(settingsProvider.notifier).initialized,
  );
  ref.listen<bool>(
    settingsProvider.select((s) => s.focusNotificationsEnabled),
    (prev, next) {
      if (prev != null && prev != next) {
        unawaited(controller.onFocusNotificationsPreferenceChanged());
      }
    },
  );
  return controller;
});
