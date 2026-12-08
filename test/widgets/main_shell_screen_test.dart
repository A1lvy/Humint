import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/core/widgets/action_hub_modal.dart';
import 'package:humint/core/widgets/add_button.dart';
import 'package:humint/core/widgets/ambient_field.dart';
import 'package:humint/core/widgets/floating_nav.dart';
import 'package:humint/features/focus/data/focus_controller.dart';
import 'package:humint/features/focus/data/focus_platform_bridge.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/data/local_focus_repository.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/focus/domain/focus_session.dart';
import 'package:humint/features/focus/presentation/focus_screen.dart';
import 'package:humint/features/tasks/presentation/widgets/add_edit_task_sheet.dart';
import 'package:humint/l10n/app_localizations.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

class _ShellFakeBridge implements FocusPlatformBridge {
  @override
  Future<bool> ensureNativeEnforcement() async => true;

  @override
  Future<FocusPlatformCapabilities> getCapabilities() async =>
      FocusPlatformCapabilities.fallback;

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async => const [];

  @override
  Future<NativeFocusState> getNativeFocusState() async =>
      NativeFocusState.inactive;

  @override
  Future<void> openAppNotificationSettings() async {}

  @override
  Future<void> openOemAutostartSettings() async {}

  @override
  Future<void> openOemBackgroundSettings() async {}

  @override
  Future<void> requestIgnoreBatteryOptimizations() async {}

  @override
  Future<void> requestExactAlarmPermission() async {}

  @override
  Future<void> requestOverlayPermission() async {}

  @override
  Future<void> requestUsageAccessPermission() async {}

  @override
  Future<void> startNativeBlockingSession({
    required String sessionId,
    String? scheduleId,
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required bool wasAutomatic,
  }) async {}

  @override
  Future<void> stopNativeBlockingSession() async {}

  @override
  Future<void> syncFocusConfig({
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required List<FocusSchedule> schedules,
    bool focusNotificationsEnabled = true,
    Set<String> dismissedOccurrences = const {},
  }) async {}

  @override
  Future<void> updateNativeBlockingSession({
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
  }) async {}
}

class _SilentNotifBackend implements NotificationBackend {
  @override
  Future<bool> areNotificationsEnabled() async => true;
  @override
  Future<bool> canScheduleExactNotifications() async => true;
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelAll() async {}
  @override
  Future<String?> getLaunchPayload() async => null;
  @override
  Future<String> getLocalTimezoneName() async => 'Asia/Jakarta';
  @override
  Future<void> initialize({
    required void Function(String? payload) onTap,
    void Function(String? payload, String actionId)? onAction,
  }) async {}
  @override
  Future<bool> requestExactAlarmsPermission() async => true;
  @override
  Future<bool> requestNotificationsPermission() async => true;
  @override
  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    required String payload,
    bool isFocusChannel = false,
  }) async {}
  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required bool exact,
    required String payload,
    bool isFocusChannel = false,
    bool includeTaskActions = false,
  }) async {}
}

void main() {
  late AppDatabase db;
  late LocalFocusRepository focusRepo;
  late _ShellFakeBridge bridge;
  late NotificationService notifService;
  late FocusController focusController;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    focusRepo = LocalFocusRepository(db);
    bridge = _ShellFakeBridge();
    notifService = NotificationService.forTesting(_SilentNotifBackend());
    focusController = FocusController(
      repository: focusRepo,
      bridge: bridge,
      notifications: notifService,
      enablePeriodicTicker: false,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildApp({
    EdgeInsets padding = const EdgeInsets.only(bottom: 48.0),
    ThemeData? theme,
    FocusSession? activeSession,
  }) {
    final router = createAppRouter(initialLocation: AppRoutes.home);
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        focusRepositoryProvider.overrideWithValue(focusRepo),
        focusPlatformBridgeProvider.overrideWithValue(bridge),
        notificationServiceProvider.overrideWithValue(notifService),
        focusControllerProvider.overrideWith((ref) => focusController),
        if (activeSession != null)
          activeFocusSessionProvider.overrideWith(
            (ref) => Stream.value(activeSession),
          ),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          devicePixelRatio: 3.0,
          padding: padding,
          viewPadding: padding,
        ),
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light(),
          routerConfig: router,
          locale: const Locale('id', 'ID'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ),
    );
  }

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('MainShellScreen, Action Hub & Navigation Regression Tests', () {
    testWidgets(
        'renders 3-tab FloatingNav without Fokus, opens frameless glass pill Action Hub with zero X buttons, hides AddButton while open, and dismisses via backdrop & back',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(AmbientField), findsOneWidget);
      final nav = find.byType(FloatingNav);
      expect(nav, findsOneWidget);
      expect(find.byType(AddButton), findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text('Hari ini')), findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text('Semua')), findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text('Statistik')), findsOneWidget);
      expect(find.text('Fokus'), findsNothing);

      // 1. Open Action Hub
      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ActionHubModal), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('What would you like to do?'), findsOneWidget);
      expect(find.text('Add Task'), findsOneWidget);
      expect(find.text('Create a task or reminder'), findsOneWidget);
      expect(find.text('Voice to Task'), findsOneWidget);
      expect(find.text('Speak to create a task'), findsOneWidget);
      expect(find.text('Focus Mode'), findsOneWidget);
      expect(find.text('Stay focused on your priorities'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);

      // Zero close X buttons inside modal or launcher
      expect(find.byKey(const ValueKey('action-hub-close-button')), findsNothing);
      expect(find.byIcon(PhosphorIconsRegular.x), findsNothing);
      expect(find.byIcon(PhosphorIconsBold.x), findsNothing);

      // Launcher button is faded out & non-interactive while modal is open
      final hiddenOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.byKey(const ValueKey('main-shell-action-hub-button')),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(hiddenOpacity.opacity, 0.0);

      // Full-pill stadium shape on floating glass cards & no enclosing card
      final clipRRects = tester.widgetList<ClipRRect>(
        find.descendant(
          of: find.byType(ActionHubModal),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clipRRects.length, 3);
      for (final clip in clipRRects) {
        expect(clip.borderRadius, BorderRadius.circular(999.0));
      }

      // macOS depth push active on underlying shell while open
      final depthPushOpen = tester.widget<AnimatedScale>(
        find.byKey(const ValueKey('main-shell-depth-push')),
      );
      expect(depthPushOpen.scale, 0.96);

      // Top-anchored header separated from centered sleek compact pills
      final headerRect = tester.getRect(
        find.byKey(const ValueKey('action-hub-header')),
      );
      final addTaskRect = tester.getRect(
        find.byKey(const ValueKey('action-hub-add-task')),
      );
      final voiceTaskRect = tester.getRect(
        find.byKey(const ValueKey('action-hub-voice-to-task')),
      );
      expect(headerRect.top, lessThanOrEqualTo(80.0));
      expect(addTaskRect.top - headerRect.bottom, greaterThanOrEqualTo(48.0));
      expect(addTaskRect.height, inInclusiveRange(58.0, 72.0));
      expect(voiceTaskRect.height, inInclusiveRange(58.0, 72.0));

      final subtitleWidget = tester.widget<Text>(
        find.text('Create a task or reminder'),
      );
      expect(subtitleWidget.maxLines, 1);

      // 4a. Dismiss by tapping outside backdrop (top-left)
      await tester.tapAt(const Offset(16, 40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(ActionHubModal), findsNothing);

      // Depth push restores to 1.0 & launcher restores after dismissal
      final depthPushClosed = tester.widget<AnimatedScale>(
        find.byKey(const ValueKey('main-shell-depth-push')),
      );
      expect(depthPushClosed.scale, 1.0);

      // Launcher button restores after dismissal
      final restoredOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.byKey(const ValueKey('main-shell-action-hub-button')),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(restoredOpacity.opacity, 1.0);

      // 4b. Re-open Action Hub & dismiss via Android system Back route pop
      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ActionHubModal), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(ActionHubModal), findsNothing);

      await cleanUp(tester);
    });

    testWidgets(
        '2. Add Task opens existing AddEditTaskSheet flow from Action Hub',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const ValueKey('action-hub-add-task')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ActionHubModal), findsNothing);
      expect(find.byType(AddEditTaskSheet), findsOneWidget);
      expect(find.text('Simpan Tugas'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets(
        '3, 5 & 6. Bottom nav switches 3 destinations with Android 15 inset, Focus Mode opens real FocusScreen, and Action Hub remains accessible everywhere',
        (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump(const Duration(milliseconds: 200));

      // 5. Switch across all 3 bottom nav destinations with Android 15 bottom padding
      await tester.tap(
        find.descendant(
          of: find.byType(FloatingNav),
          matching: find.text('Semua'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Semua Tugas'), findsOneWidget);

      // 6a. Action Hub accessible on "Semua" and dismissible via gap between pills
      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ActionHubModal), findsOneWidget);
      final addTaskBottom = tester.getBottomLeft(
        find.byKey(const ValueKey('action-hub-add-task')),
      );
      final voiceTop = tester.getTopLeft(
        find.byKey(const ValueKey('action-hub-voice-to-task')),
      );
      final gapPoint = Offset(
        addTaskBottom.dx + 40.0,
        (addTaskBottom.dy + voiceTop.dy) / 2.0,
      );
      await tester.tapAt(gapPoint);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(ActionHubModal), findsNothing);

      // Switch to "Statistik"
      await tester.tap(
        find.descendant(
          of: find.byType(FloatingNav),
          matching: find.text('Statistik'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Statistik Belajar'), findsOneWidget);

      // 6b & 3. Open Action Hub on "Statistik" and tap "Focus Mode"
      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ActionHubModal), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('action-hub-focus-mode')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Modal dismissed & real FocusScreen rendered
      expect(find.byType(ActionHubModal), findsNothing);
      expect(find.byType(FocusScreen), findsOneWidget);
      expect(find.text('Mode Fokus'), findsOneWidget);
      expect(find.text('Mulai Fokus Cepat'), findsOneWidget);

      // Navigate back from FocusScreen -> returns to Statistik shell cleanly
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.byType(FocusScreen), findsNothing);
      expect(find.text('Statistik Belajar'), findsOneWidget);
      expect(find.byType(AddButton), findsOneWidget);

      // 6c. Action Hub remains accessible after returning from Focus Mode
      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ActionHubModal), findsOneWidget);
      await tester.tapAt(const Offset(16, 40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(ActionHubModal), findsNothing);

      // Switch back to "Hari ini"
      await tester.tap(
        find.descendant(
          of: find.byType(FloatingNav),
          matching: find.text('Hari ini'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.byType(AddButton), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets(
        'highlights Focus Mode pill with inverted active glass surface when Focus Mode is active and renders cleanly in dark mode',
        (tester) async {
      final now = DateTime.now().toUtc();
      final activeSession = FocusSession(
        id: 'active-focus-1',
        label: 'Deep Work',
        startedAt: now.subtract(const Duration(minutes: 5)),
        plannedEndAt: now.add(const Duration(minutes: 25)),
        status: FocusSessionStatus.active,
      );

      await tester.pumpWidget(
        buildApp(
          theme: AppTheme.dark(),
          activeSession: activeSession,
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byType(AddButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ActionHubModal), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Stay focused on your priorities'), findsNothing);

      final activeSurface = tester.widget<Container>(
        find.byKey(const ValueKey('action-hub-focus-mode-active')),
      );
      final decoration = activeSurface.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xF5F8FAFC));
      expect(decoration.borderRadius, BorderRadius.circular(999.0));

      final focusTitle = tester.widget<Text>(find.text('Focus Mode'));
      expect(focusTitle.style?.color, const Color(0xFF101418));

      await cleanUp(tester);
    });
  });
}
