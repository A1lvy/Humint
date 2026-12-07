import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:home_widget/home_widget.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/core/widgets/home_widget_database_sync.dart';
import 'package:humint/core/widgets/home_widget_service.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/onboarding/data/onboarding_provider.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:humint/features/splash/presentation/splash_overlay.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _prewarmBrandLogo() async {
  final completer = Completer<void>();
  final stream = const AssetImage(HumintSplashOverlay.logoAsset)
      .resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (_, __) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete();
    },
    onError: (_, __) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete();
    },
  );
  stream.addListener(listener);
  await completer.future.timeout(
    const Duration(milliseconds: 300),
    onTimeout: () => stream.removeListener(listener),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait locked on mobile devices
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Edge-to-edge transparent system bars
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  // Pre-decode official logo alongside startup init so frame 1 matches native splash.
  await Future.wait([
    _prewarmBrandLogo(),
    NotificationService.instance.initialize(),
    HomeWidgetService.initialize(),
  ]);
  final launchPayload = await NotificationService.instance.getLaunchPayload();
  final notificationTaskId =
      NotificationService.extractTaskIdFromPayload(launchPayload);
  final launchToFocus = NotificationService.isFocusPayload(launchPayload);
  final widgetTaskId = await HomeWidgetService.getLaunchTaskId();
  final launchTaskId = notificationTaskId ?? widgetTaskId;

  // Check onboarding status
  final prefs = await SharedPreferences.getInstance();
  final isCompleted = prefs.getBool(kOnboardingCompleteKey) ?? false;
  final initialLocation = resolveInitialRoute(
    onboardingCompleted: isCompleted,
    launchTaskId: launchTaskId,
    launchToFocus: launchToFocus,
  );

  runApp(
    ProviderScope(
      child: HumintApp(initialLocation: initialLocation),
    ),
  );
}

/// Resolves the startup route while preserving onboarding and notification
/// deep-link precedence.
String resolveInitialRoute({
  required bool onboardingCompleted,
  String? launchTaskId,
  bool launchToFocus = false,
}) {
  if (!onboardingCompleted) return AppRoutes.onboarding;
  if (launchToFocus) return AppRoutes.focus;
  if (launchTaskId != null && launchTaskId.isNotEmpty) {
    return '/task/$launchTaskId';
  }
  return AppRoutes.home;
}

/// The root Humint application widget.
class HumintApp extends ConsumerStatefulWidget {
  const HumintApp({
    super.key,
    this.initialLocation = AppRoutes.home,
    this.showSplash = true,
  });

  final String initialLocation;
  final bool showSplash;

  @override
  ConsumerState<HumintApp> createState() => _HumintAppState();
}

class _HumintAppState extends ConsumerState<HumintApp>
    with WidgetsBindingObserver {
  late final GoRouter _router;
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router = createAppRouter(initialLocation: widget.initialLocation);

    NotificationService.instance.setOnTaskTap((taskId) {
      _router.push('/task/$taskId');
    });
    NotificationService.instance.setOnFocusTap(() {
      _router.go(AppRoutes.focus);
    });
    NotificationService.instance.setOnTaskAction((taskId, actionId) async {
      final taskRepo = ref.read(taskRepositoryProvider);
      final task = await taskRepo.getById(taskId);
      if (task == null || task.isDeleted) return;

      if (actionId == FlutterNotificationBackend.actionMarkDone) {
        await taskRepo.markDone(taskId);
      } else if (actionId == FlutterNotificationBackend.actionSnooze15m) {
        final subjects = await ref.read(subjectRepositoryProvider).watchAll().first;
        final subjectName = task.subjectId != null
            ? subjects
                .where((s) => s.id == task.subjectId)
                .map((s) => s.name)
                .firstOrNull
            : null;
        await NotificationService.instance.snoozeTask(
          task,
          subjectName: subjectName,
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_syncFocusMode());
    });

    if (!kIsWeb && HomeWidgetService.isSyncEnabled) {
      _widgetClickSub = HomeWidget.widgetClicked.listen((uri) {
        if (uri == null) return;
        if (NotificationService.isFocusPayload(uri.toString())) {
          _router.go(AppRoutes.focus);
          return;
        }
        final taskId =
            NotificationService.extractTaskIdFromPayload(uri.toString());
        if (taskId != null) {
          _router.push('/task/$taskId');
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_syncWidgets());
      });
    }
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_checkTimezoneOnResume());
      unawaited(_syncWidgets());
      unawaited(_syncFocusMode());
    }
  }

  Future<void> _syncFocusMode() async {
    await ref.read(settingsProvider.notifier).initialized;
    await ref.read(focusControllerProvider.notifier).syncEverything();
  }

  Future<void> _syncWidgets() async {
    if (!HomeWidgetService.isSyncEnabled) return;
    final db = ref.read(databaseProvider);
    await HomeWidgetDatabaseSync.sync(db);
  }

  Future<void> _checkTimezoneOnResume() async {
    final taskRepo = ref.read(taskRepositoryProvider);
    final subjectRepo = ref.read(subjectRepositoryProvider);
    final pendingTasks = await taskRepo.getPendingReminders();
    if (pendingTasks.isEmpty) return;

    final subjects = await subjectRepo.watchAll().first;
    final subjectNames = {for (final s in subjects) s.id: s.name};

    await NotificationService.instance.checkTimezoneAndReschedule(
      pendingTasks,
      subjectNames: subjectNames,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    NotificationService.instance.remindersEnabled = settings.remindersEnabled;
    NotificationService.instance.focusNotificationsEnabled =
        settings.focusNotificationsEnabled;

    return MaterialApp.router(
      title: 'Humint',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: settings.reduceGlass,
          ),
          child: HumintSplashOverlay(
            enabled: widget.showSplash,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      locale: const Locale('id', 'ID'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
