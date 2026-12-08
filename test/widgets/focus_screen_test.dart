import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/core/database/database_provider.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/features/focus/data/focus_controller.dart';
import 'package:humint/features/focus/data/focus_platform_bridge.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/data/local_focus_repository.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/focus/presentation/focus_screen.dart';
import 'package:humint/features/focus/presentation/widgets/focus_permission_setup_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

class _WidgetFakeBridge implements FocusPlatformBridge {
  NativeFocusState _state = NativeFocusState.inactive;
  List<InstalledAppInfo> installedApps = const [];
  int requestIgnoreBatteryCount = 0;
  int openAutostartCount = 0;
  int openBackgroundCount = 0;
  FocusPlatformCapabilities capabilities = const FocusPlatformCapabilities(
    supportsSystemAppBlocking: false,
    supportsInstalledAppsQuery: false,
    hasUsageAccessPermission: false,
    hasOverlayPermission: false,
    hasExactAlarmPermission: true,
    platformMode: 'ios_guided',
  );

  @override
  Future<FocusPlatformCapabilities> getCapabilities() async => capabilities;

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async => installedApps;

  @override
  Future<NativeFocusState> getNativeFocusState() async => _state;

  @override
  Future<void> openAppNotificationSettings() async {}

  @override
  Future<void> requestIgnoreBatteryOptimizations() async {
    requestIgnoreBatteryCount++;
  }

  @override
  Future<void> openOemAutostartSettings() async {
    openAutostartCount++;
  }

  @override
  Future<void> openOemBackgroundSettings() async {
    openBackgroundCount++;
  }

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
  }) async {
    _state = NativeFocusState(
      isActive: true,
      sessionId: sessionId,
      scheduleId: scheduleId,
      label: label,
      endEpochMs: endAtUtc.millisecondsSinceEpoch,
      wasAutomatic: wasAutomatic,
      isEnforcementActive: capabilities.supportsSystemAppBlocking &&
          capabilities.hasAllAndroidBlockingPermissions,
      enforcementError: capabilities.supportsSystemAppBlocking &&
              !capabilities.hasOverlayPermission
          ? 'missing_overlay_permission'
          : null,
    );
  }

  @override
  Future<void> stopNativeBlockingSession() async {
    _state = NativeFocusState.inactive;
  }

  @override
  Future<bool> ensureNativeEnforcement() async => true;

  @override
  Future<void> updateNativeBlockingSession({
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
  }) async {}

  @override
  Future<void> syncFocusConfig({
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required List<FocusSchedule> schedules,
    bool focusNotificationsEnabled = true,
    Set<String> dismissedOccurrences = const {},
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
  late LocalFocusRepository repo;
  late _WidgetFakeBridge bridge;
  late NotificationService notifService;
  late FocusController controller;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    repo = LocalFocusRepository(db);
    bridge = _WidgetFakeBridge();
    notifService = NotificationService.forTesting(_SilentNotifBackend());
    controller = FocusController(
      repository: repo,
      bridge: bridge,
      notifications: notifService,
      enablePeriodicTicker: false,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> cleanUp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  Widget buildTestWidget() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        focusRepositoryProvider.overrideWithValue(repo),
        focusPlatformBridgeProvider.overrideWithValue(bridge),
        notificationServiceProvider.overrideWithValue(notifService),
        focusControllerProvider.overrideWith((ref) => controller),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const FocusScreen(),
      ),
    );
  }

  testWidgets('starts and stops quick focus session on FocusScreen',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Mode Fokus'), findsOneWidget);
    expect(find.text('Mulai Fokus Cepat'), findsOneWidget);

    await tester.tap(find.text('25 mnt'));
    await tester.pumpAndSettle();

    expect(find.text('Fokus 25 Menit'), findsOneWidget);
    expect(find.text('Akhiri Sesi'), findsOneWidget);

    await tester.tap(find.text('Akhiri Sesi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Akhiri'));
    await tester.pumpAndSettle();

    expect(find.text('Mulai Fokus Cepat'), findsOneWidget);
    await cleanUp(tester);
  });

  testWidgets('creates schedule and manages blocked/allowed app rules',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: true,
      hasOverlayPermission: true,
      hasExactAlarmPermission: true,
      hasNotificationPermission: true,
      isIgnoringBatteryOptimizations: true,
      platformMode: 'android_native',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Open schedule sheet
    await tester.tap(find.text('Tambah Jadwal'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Belajar Sore');
    await tester.tap(find.text('Simpan Jadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Belajar Sore'), findsOneWidget);

    // Open app rules sheet for Diblokir
    await tester.ensureVisible(find.text('Aplikasi Diblokir'));
    await tester.tap(find.text('Aplikasi Diblokir'));
    await tester.pumpAndSettle();

    expect(find.text('Aturan Aplikasi'), findsOneWidget);

    final listScrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Instagram'),
      150,
      scrollable: listScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Instagram'), findsOneWidget);

    // Toggle Instagram blocked switch
    final instagramRow = find.ancestor(
      of: find.text('Instagram'),
      matching: find.byType(Row),
    );
    await tester.tap(
      find.descendant(of: instagramRow, matching: find.byType(Switch)).first,
    );
    await tester.pumpAndSettle();

    // Switch to Allowed tab and verify
    await tester.tap(find.text('Diizinkan (Pengecualian)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('WhatsApp'),
      150,
      scrollable: listScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsOneWidget);

    final rules = await repo.getAppRules();
    expect(rules.any((r) => r.packageId == 'com.instagram.android' && r.isBlocked), isTrue);
    await cleanUp(tester);
  });

  testWidgets(
      'displays honest Android missing overlay/exact alarm warnings when permissions unavailable',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: true,
      hasOverlayPermission: false,
      hasExactAlarmPermission: false,
      platformMode: 'android_native',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Auto-shows guided permission sheet on entry when permissions are missing
    expect(find.byType(FocusPermissionSetupSheet), findsOneWidget);
    expect(find.text('Permissions Needed'), findsOneWidget);
    expect(find.text('3 of 5 ready'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('focus-permission-later-btn')));
    await tester.pumpAndSettle();
    expect(find.byType(FocusPermissionSetupSheet), findsNothing);

    // Compact warning banner stays visible at the top of FocusScreen
    expect(
      find.byKey(const ValueKey('focus-setup-incomplete-banner')),
      findsOneWidget,
    );
    expect(
      find.text('Setup incomplete · Tap to enable permissions'),
      findsOneWidget,
    );

    expect(find.text('Izin Blokir Aplikasi Diperlukan'), findsOneWidget);
    expect(
      find.text('Tampil di Atas Aplikasi Lain (Overlay)'),
      findsOneWidget,
    );
    expect(
      find.text('Alarm Tepat Waktu (agar jadwal tidak tertunda)'),
      findsOneWidget,
    );

    // Trying to start Focus Mode while incomplete re-opens the popup guard
    await tester.tap(find.text('25 mnt'));
    await tester.pumpAndSettle();
    expect(find.byType(FocusPermissionSetupSheet), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('focus-permission-later-btn')));
    await tester.pumpAndSettle();

    await cleanUp(tester);
  });

  testWidgets(
      'shows Android notification, battery optimization, and Xiaomi/HyperOS helper shortcuts',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: true,
      hasOverlayPermission: true,
      hasExactAlarmPermission: true,
      hasNotificationPermission: false,
      isIgnoringBatteryOptimizations: false,
      isXiaomiHyperOs: true,
      deviceManufacturer: 'Xiaomi',
      platformMode: 'android_native',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Auto-shows popup with conditional HyperOS item; dismiss via Later to inspect cards
    expect(find.byType(FocusPermissionSetupSheet), findsOneWidget);
    expect(find.text('3 of 6 ready'), findsOneWidget);
    expect(find.byKey(const ValueKey('perm-step-hyperos')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('focus-permission-later-btn')));
    await tester.pumpAndSettle();

    expect(
      find.text('Notifikasi Layanan Fokus (wajib untuk pemblokir aktif)'),
      findsOneWidget,
    );
    expect(
      find.text('Baterai Tanpa Batas (hindari layanan mati otomatis)'),
      findsOneWidget,
    );
    expect(find.text('Optimasi Xiaomi / HyperOS'), findsOneWidget);
    expect(find.text('Mulai Otomatis (Autostart)'), findsOneWidget);
    expect(find.text('Jendela Pop-up Latar Belakang'), findsOneWidget);

    final batteryBtn = find
        .descendant(
          of: find.ancestor(
            of: find.text('Baterai Tanpa Batas (hindari layanan mati otomatis)'),
            matching: find.byType(Row),
          ),
          matching: find.text('Izinkan'),
        )
        .first;
    await tester.ensureVisible(batteryBtn);
    await tester.pumpAndSettle();
    await tester.tap(batteryBtn);
    await tester.pump();
    expect(bridge.requestIgnoreBatteryCount, 1);

    final autostartBtn = find
        .descendant(
          of: find.ancestor(
            of: find.text('Mulai Otomatis (Autostart)'),
            matching: find.byType(Row),
          ),
          matching: find.text('Buka'),
        )
        .first;
    await tester.ensureVisible(autostartBtn);
    await tester.pumpAndSettle();
    await tester.tap(autostartBtn);
    await tester.pump();
    expect(bridge.openAutostartCount, 1);

    final backgroundBtn = find
        .descendant(
          of: find.ancestor(
            of: find.text('Jendela Pop-up Latar Belakang'),
            matching: find.byType(Row),
          ),
          matching: find.text('Buka'),
        )
        .first;
    await tester.ensureVisible(backgroundBtn);
    await tester.pumpAndSettle();
    await tester.tap(backgroundBtn);
    await tester.pump();
    expect(bridge.openBackgroundCount, 1);

    await cleanUp(tester);
  });

  testWidgets(
      'AppRulesSheet keeps real SEA TikTok package and avoids phantom preset duplicate',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: true,
      hasOverlayPermission: true,
      hasExactAlarmPermission: true,
      hasNotificationPermission: true,
      isIgnoringBatteryOptimizations: true,
      platformMode: 'android_native',
    );
    bridge.installedApps = const [
      InstalledAppInfo(
        packageId: 'com.ss.android.ugc.trill',
        appName: 'TikTok',
        category: 'Aplikasi',
      ),
      InstalledAppInfo(
        packageId: 'com.snapchat.android',
        appName: 'Snapchat',
        category: 'Aplikasi',
      ),
    ];

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Aplikasi Diblokir'));
    await tester.tap(find.text('Aplikasi Diblokir'));
    await tester.pumpAndSettle();

    final listScrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('TikTok'),
      150,
      scrollable: listScrollable,
    );
    await tester.pumpAndSettle();

    expect(find.text('TikTok'), findsOneWidget);
    expect(find.textContaining('com.ss.android.ugc.trill'), findsOneWidget);
    expect(find.textContaining('com.zhiliaoapp.musically'), findsNothing);

    await cleanUp(tester);
  });

  testWidgets(
      'FocusPermissionSetupSheet stays hidden when all Android permissions are already granted',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: true,
      hasOverlayPermission: true,
      hasExactAlarmPermission: true,
      hasNotificationPermission: true,
      isIgnoringBatteryOptimizations: true,
      isXiaomiHyperOs: false,
      platformMode: 'android_native',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byType(FocusPermissionSetupSheet), findsNothing);
    expect(
      find.byKey(const ValueKey('focus-setup-incomplete-banner')),
      findsNothing,
    );

    await cleanUp(tester);
  });

  testWidgets(
      'FocusPermissionSetupSheet refreshes live on AppLifecycleState.resumed and flips to All set',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: false,
      hasOverlayPermission: false,
      hasExactAlarmPermission: true,
      hasNotificationPermission: true,
      isIgnoringBatteryOptimizations: true,
      isXiaomiHyperOs: false,
      platformMode: 'android_native',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byType(FocusPermissionSetupSheet), findsOneWidget);
    expect(find.text('3 of 5 ready'), findsOneWidget);
    expect(find.byKey(const ValueKey('perm-step-hyperos')), findsNothing);

    // User grants permissions in Android Settings and returns to Humint
    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: true,
      hasOverlayPermission: true,
      hasExactAlarmPermission: true,
      hasNotificationPermission: true,
      isIgnoringBatteryOptimizations: true,
      isXiaomiHyperOs: false,
      platformMode: 'android_native',
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('All set!'), findsOneWidget);
    expect(find.text('5 of 5 ready'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('focus-permission-continue-btn')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FocusPermissionSetupSheet), findsNothing);
    expect(
      find.byKey(const ValueKey('focus-setup-incomplete-banner')),
      findsNothing,
    );

    await cleanUp(tester);
  });

  testWidgets(
      'FocusPermissionSetupSheet HyperOS item opens settings and persists manual checkbox confirmation',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: true,
      hasOverlayPermission: true,
      hasExactAlarmPermission: true,
      hasNotificationPermission: true,
      isIgnoringBatteryOptimizations: true,
      isXiaomiHyperOs: true,
      deviceManufacturer: 'Xiaomi',
      platformMode: 'android_native',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byType(FocusPermissionSetupSheet), findsOneWidget);
    expect(find.text('5 of 6 ready'), findsOneWidget);
    expect(find.byKey(const ValueKey('perm-step-hyperos')), findsOneWidget);

    final openSettingsBtn = find.descendant(
      of: find.byKey(const ValueKey('perm-step-hyperos')),
      matching: find.text('Open Settings'),
    );
    await tester.ensureVisible(openSettingsBtn);
    await tester.pumpAndSettle();
    await tester.tap(openSettingsBtn);
    await tester.pump();
    expect(bridge.openBackgroundCount, 1);

    final checkbox = find.byKey(const ValueKey('focus-hyperos-confirm-checkbox'));
    await tester.ensureVisible(checkbox);
    await tester.pumpAndSettle();
    await tester.tap(checkbox);
    await tester.pumpAndSettle();

    expect(find.text('6 of 6 ready'), findsOneWidget);
    expect(find.text('All set!'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(FocusController.hyperOsConfirmedPrefsKey), isTrue);

    await tester.tap(
      find.byKey(const ValueKey('focus-permission-continue-btn')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FocusPermissionSetupSheet), findsNothing);

    await cleanUp(tester);
  });

  testWidgets(
      're-opens permission popup when enabling a schedule while setup is incomplete',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await repo.createSchedule(
      name: 'Malam',
      daysOfWeek: const {1, 2, 3, 4, 5},
      startMinutes: 19 * 60,
      endMinutes: 21 * 60,
      isEnabled: false,
    );

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: true,
      supportsInstalledAppsQuery: true,
      hasUsageAccessPermission: false,
      hasOverlayPermission: true,
      hasExactAlarmPermission: true,
      hasNotificationPermission: true,
      isIgnoringBatteryOptimizations: true,
      platformMode: 'android_native',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('focus-permission-later-btn')));
    await tester.pumpAndSettle();
    expect(find.byType(FocusPermissionSetupSheet), findsNothing);

    final scheduleSwitch = find.byType(Switch).first;
    await tester.ensureVisible(scheduleSwitch);
    await tester.pumpAndSettle();
    await tester.tap(scheduleSwitch);
    await tester.pumpAndSettle();

    expect(find.byType(FocusPermissionSetupSheet), findsOneWidget);

    await cleanUp(tester);
  });

  testWidgets(
      'renders clean iOS Guided Focus Mode without Android-only app-blocking controls',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    bridge.capabilities = const FocusPlatformCapabilities(
      supportsSystemAppBlocking: false,
      supportsInstalledAppsQuery: false,
      hasUsageAccessPermission: false,
      hasOverlayPermission: false,
      hasExactAlarmPermission: true,
      platformMode: 'ios_guided',
    );

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byType(FocusPermissionSetupSheet), findsNothing);
    expect(find.byKey(const ValueKey('ios-guided-mode-card')), findsOneWidget);
    expect(find.text('Mode Fokus Terpandu (iOS)'), findsOneWidget);
    expect(find.text('ATURAN APLIKASI'), findsNothing);
    expect(find.text('Aplikasi Diblokir'), findsNothing);
    expect(find.text('Aplikasi Diizinkan (Pengecualian)'), findsNothing);

    await tester.tap(find.text('25 mnt'));
    await tester.pumpAndSettle();

    expect(find.text('Fokus 25 Menit'), findsOneWidget);
    expect(
      find.text('Mode Fokus Terpandu · Pengingat & layar fokus aktif'),
      findsOneWidget,
    );

    await tester.tap(find.text('Akhiri Sesi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Akhiri'));
    await tester.pumpAndSettle();

    await cleanUp(tester);
  });
}
