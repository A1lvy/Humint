import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/features/focus/data/focus_platform_bridge.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/settings/data/package_info_provider.dart';
import 'package:humint/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpySettingsBridge implements FocusPlatformBridge {
  int requestExactAlarmCount = 0;
  int openNotifSettingsCount = 0;

  @override
  Future<bool> ensureNativeEnforcement() async => false;

  @override
  Future<FocusPlatformCapabilities> getCapabilities() async =>
      FocusPlatformCapabilities.fallback;

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async => const [];

  @override
  Future<NativeFocusState> getNativeFocusState() async =>
      NativeFocusState.inactive;

  @override
  Future<void> openAppNotificationSettings() async {
    openNotifSettingsCount++;
  }

  @override
  Future<void> openOemAutostartSettings() async {}

  @override
  Future<void> openOemBackgroundSettings() async {}

  @override
  Future<void> requestIgnoreBatteryOptimizations() async {}

  @override
  Future<void> requestExactAlarmPermission() async {
    requestExactAlarmCount++;
  }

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mockPackageInfo({
    required String version,
    required String buildNumber,
  }) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppPackageInfoReader.channel, (call) async {
      if (call.method == 'getPackageInfo') {
        return <String, String>{
          'version': version,
          'buildNumber': buildNumber,
        };
      }
      return null;
    });
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockPackageInfo(version: '0.3.0', buildNumber: '3');
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppPackageInfoReader.channel, null);
  });

  Widget createTestWidget() {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const SettingsScreen(),
      ),
    );
  }

  testWidgets('renders all settings sections and controls', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    // Verify Title
    expect(find.text('Pengaturan'), findsOneWidget);

    // Verify Sections
    expect(find.text('TAMPILAN & TEMA'), findsOneWidget);
    expect(find.text('Sistem'), findsOneWidget);
    expect(find.text('Terang'), findsOneWidget);
    expect(find.text('Gelap'), findsOneWidget);
    expect(find.text('Kurangi efek kaca'), findsOneWidget);

    expect(find.text('NOTIFIKASI & PENGINGAT'), findsOneWidget);
    expect(find.text('Pengingat Tugas'), findsOneWidget);
    expect(find.text('Pengingat Default'), findsOneWidget);
    expect(find.text('Notifikasi Mode Fokus'), findsOneWidget);
    expect(find.text('AKADEMIK'), findsOneWidget);

    await tester.ensureVisible(find.text('TENTANG HUMINT'));
    expect(find.text('DATA & CADANGAN'), findsOneWidget);
    expect(find.text('TENTANG HUMINT'), findsOneWidget);

    // Verify Academic tiles
    expect(find.text('Kelola Mata Pelajaran'), findsOneWidget);
    expect(find.text('Mode Fokus & Blokir Aplikasi'), findsOneWidget);

    // Verify Backup tile
    expect(find.text('Ekspor Cadangan (JSON)'), findsOneWidget);

    // Verify About Card displays dynamic version and build number
    expect(find.text('HUMINT'), findsOneWidget);
    expect(find.text('v0.3.0'), findsOneWidget);
    expect(find.text('Build 3'), findsOneWidget);
    expect(find.text('Lisensi Sumber Terbuka'), findsOneWidget);
  });

  testWidgets('displays dynamic package metadata in About and LicensePage',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    mockPackageInfo(version: '1.4.0', buildNumber: '9');

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('v1.4.0'), findsOneWidget);
    expect(find.text('Build 9'), findsOneWidget);

    await tester.ensureVisible(find.text('Lisensi Sumber Terbuka'));
    await tester.tap(find.text('Lisensi Sumber Terbuka'));
    await tester.pumpAndSettle();

    expect(find.text('1.4.0+9'), findsOneWidget);
  });

  testWidgets('tapping theme button switches selection', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestWidget());
    await tester.pump();

    // Tap 'Gelap'
    await tester.tap(find.text('Gelap'));
    await tester.pump();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('pref_theme_mode'), 'dark');
  });

  testWidgets(
      'shows dedicated exact alarm permission action when exact alarms denied',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final spyBridge = _SpySettingsBridge();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationPermissionStatusProvider.overrideWith(
            (ref) async => const NotificationPermissionStatus(
              notificationsEnabled: true,
              exactAlarmsAllowed: false,
            ),
          ),
          focusPlatformBridgeProvider.overrideWithValue(spyBridge),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Alarm tepat waktu belum diizinkan (mode hemat aktif).'),
      findsOneWidget,
    );
    expect(find.text('Izinkan Alarm Tepat Waktu'), findsOneWidget);

    await tester.tap(find.text('Izinkan Alarm Tepat Waktu'));
    await tester.pump();
    expect(spyBridge.requestExactAlarmCount, 1);
    expect(spyBridge.openNotifSettingsCount, 0);

    await tester.tap(find.text('Pengaturan OS'));
    await tester.pump();
    expect(spyBridge.openNotifSettingsCount, 1);
  });
}
