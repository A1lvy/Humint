import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/features/onboarding/data/onboarding_provider.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android only: portrait locked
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

  // Initialize notification channel & local timezone (does NOT prompt permissions)
  await NotificationService.instance.initialize();
  final launchTaskId = await NotificationService.instance.getLaunchTaskId();

  // Check onboarding status
  final prefs = await SharedPreferences.getInstance();
  final isCompleted = prefs.getBool(kOnboardingCompleteKey) ?? false;
  final initialLocation = !isCompleted
      ? AppRoutes.onboarding
      : (launchTaskId != null ? '/task/$launchTaskId' : AppRoutes.home);

  runApp(
    ProviderScope(
      child: HumintApp(initialLocation: initialLocation),
    ),
  );
}

/// The root Humint application widget.
class HumintApp extends ConsumerStatefulWidget {
  const HumintApp({super.key, this.initialLocation = AppRoutes.home});

  final String initialLocation;

  @override
  ConsumerState<HumintApp> createState() => _HumintAppState();
}

class _HumintAppState extends ConsumerState<HumintApp>
    with WidgetsBindingObserver {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router = createAppRouter(initialLocation: widget.initialLocation);

    NotificationService.instance.setOnTaskTap((taskId) {
      _router.push('/task/$taskId');
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkTimezoneOnResume();
    }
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
          child: child ?? const SizedBox.shrink(),
        );
      },
      locale: const Locale('id', 'ID'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
