import 'dart:async';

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
import 'package:humint/features/focus/data/focus_controller.dart';
import 'package:humint/features/focus/data/focus_platform_bridge.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/data/local_focus_repository.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/tasks/data/local_task_repository.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/widgets/add_edit_task_sheet.dart';
import 'package:humint/features/voice/data/voice_input_service.dart';
import 'package:humint/features/voice/data/voice_providers.dart';
import 'package:humint/features/voice/presentation/voice_orb_visualizer.dart';
import 'package:humint/features/voice/presentation/voice_to_task_overlay.dart';
import 'package:humint/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

class _FakeVoiceInputService implements VoiceInputService {
  final StreamController<VoiceInputEvent> _controller =
      StreamController<VoiceInputEvent>.broadcast();

  bool available = true;
  bool permissionGranted = true;
  bool grantOnRequest = true;
  final List<String> startedLocales = [];
  int requestPermissionCount = 0;
  int cancelCount = 0;
  int stopCount = 0;
  int openSettingsCount = 0;

  @override
  Stream<VoiceInputEvent> get events => _controller.stream;

  void emit(VoiceInputEvent event) => _controller.add(event);

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<bool> requestPermission() async {
    requestPermissionCount++;
    permissionGranted = grantOnRequest;
    return permissionGranted;
  }

  @override
  Future<bool> startListening({
    required String localeId,
    bool preferOffline = true,
  }) async {
    if (!available || !permissionGranted) return false;
    startedLocales.add(localeId);
    emit(const VoiceInputEvent(status: VoiceSessionStatus.listening));
    return true;
  }

  @override
  Future<void> stopListening() async {
    stopCount++;
  }

  @override
  Future<void> cancelListening() async {
    cancelCount++;
  }

  @override
  Future<void> openAppSettings() async {
    openSettingsCount++;
  }

  @override
  void dispose() {
    _controller.close();
  }
}

class _FakeBridge implements FocusPlatformBridge {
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
  Future<void> requestExactAlarmPermission() async {}
  @override
  Future<void> requestIgnoreBatteryOptimizations() async {}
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
  late LocalTaskRepository taskRepo;
  late LocalFocusRepository focusRepo;
  late NotificationService notifService;
  late FocusController focusController;
  late _FakeVoiceInputService voiceService;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    notifService = NotificationService.forTesting(_SilentNotifBackend());
    taskRepo = LocalTaskRepository(db, scheduler: notifService);
    focusRepo = LocalFocusRepository(db);
    focusController = FocusController(
      repository: focusRepo,
      bridge: _FakeBridge(),
      notifications: notifService,
      enablePeriodicTicker: false,
    );
    voiceService = _FakeVoiceInputService();
  });

  tearDown(() async {
    voiceService.dispose();
    await db.close();
  });

  Widget buildApp(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final router = createAppRouter(initialLocation: AppRoutes.home);
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        taskRepositoryProvider.overrideWithValue(taskRepo),
        focusRepositoryProvider.overrideWithValue(focusRepo),
        focusPlatformBridgeProvider.overrideWithValue(_FakeBridge()),
        notificationServiceProvider.overrideWithValue(notifService),
        focusControllerProvider.overrideWith((ref) => focusController),
        voiceInputServiceProvider.overrideWithValue(voiceService),
      ],
      child: MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          devicePixelRatio: 3.0,
          padding: EdgeInsets.only(bottom: 48.0),
          viewPadding: EdgeInsets.only(bottom: 48.0),
          disableAnimations: true,
        ),
        child: MaterialApp.router(
          theme: AppTheme.dark(),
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

  group('Voice-to-Task End-to-End Widget Tests', () {
    testWidgets(
        'Action Hub -> Voice overlay shows live orb, partial transcript, Mute/Unmute, and Close',
        (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump(const Duration(milliseconds: 100));

      // Open Action Hub and tap Voice to Task
      await tester.tap(find.byType(AddButton));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(ActionHubModal), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('action-hub-voice-to-task')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      expect(find.byType(VoiceToTaskOverlay), findsOneWidget);
      expect(find.byType(VoiceOrbVisualizer), findsOneWidget);
      expect(find.text('Mendengarkan...'), findsOneWidget);
      expect(voiceService.startedLocales, ['id-ID']);

      // Emit live amplitude and partial transcript
      voiceService.emit(const VoiceInputEvent(soundLevel: 0.72));
      voiceService.emit(
        const VoiceInputEvent(partialTranscript: 'Kumpulkan laporan jaringan'),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Kumpulkan laporan jaringan'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-confirm-button')), findsOneWidget);

      // Mute pauses capture cleanly without closing overlay
      await tester.tap(find.byKey(const ValueKey('voice-mute-button')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(VoiceToTaskOverlay), findsOneWidget);
      expect(find.text('Dijeda · Ketuk ✓ atau mikrofon'), findsOneWidget);
      expect(voiceService.cancelCount, 1);

      // Unmute resumes capture cleanly
      await tester.tap(find.byKey(const ValueKey('voice-mute-button')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Mendengarkan...'), findsOneWidget);
      expect(voiceService.startedLocales.length, 2);

      // Cancel / Close dismisses overlay without opening Confirmation sheet
      await tester.tap(find.byKey(const ValueKey('voice-close-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(VoiceToTaskOverlay), findsNothing);
      expect(find.byType(AddEditTaskSheet), findsNothing);

      await cleanUp(tester);
    });

    testWidgets(
        'permission denied renders clear recovery UI without crashing',
        (tester) async {
      voiceService.permissionGranted = false;
      voiceService.grantOnRequest = false;

      await tester.pumpWidget(buildApp(tester));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byType(AddButton));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('action-hub-voice-to-task')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      expect(find.byType(VoiceToTaskOverlay), findsOneWidget);
      expect(find.text('Akses mikrofon diperlukan'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);

      // Tapping bottom mic button triggers settings recovery cleanly
      await tester.tap(find.byKey(const ValueKey('voice-mute-button')));
      await tester.pump();
      expect(voiceService.openSettingsCount, 1);

      await tester.tap(find.byKey(const ValueKey('voice-close-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(VoiceToTaskOverlay), findsNothing);
      await cleanUp(tester);
    });

    testWidgets(
        'completes speech -> opens confirmation sheet with transcript banner, supports Re-record, and saves parsed task',
        (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump(const Duration(milliseconds: 100));

      // Open Voice overlay
      await tester.tap(find.byType(AddButton));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('action-hub-voice-to-task')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      // Emit partial: verify it does NOT finalize early at 2.3s, then completes at 3.5s
      voiceService.emit(
        const VoiceInputEvent(
          partialTranscript:
              'Ingatkan aku kumpulkan laporan jaringan besok jam 7 malam penting',
        ),
      );
      await tester.pump(const Duration(milliseconds: 2300));
      expect(find.byType(VoiceToTaskOverlay), findsOneWidget);
      expect(find.byType(AddEditTaskSheet), findsNothing);

      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 350));

      // Confirmation sheet pre-filled with parsed fields & raw transcript
      expect(find.byType(AddEditTaskSheet), findsOneWidget);
      expect(find.text('Konfirmasi Tugas'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('voice-transcript-banner')),
        findsOneWidget,
      );
      expect(
        find.text(
          '"Ingatkan aku kumpulkan laporan jaringan besok jam 7 malam penting"',
        ),
        findsOneWidget,
      );
      expect(find.text('Kumpulkan laporan jaringan'), findsOneWidget);

      // Re-record jumps cleanly back to VoiceToTaskOverlay
      await tester.tap(find.byKey(const ValueKey('voice-rerecord-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      expect(find.byType(VoiceToTaskOverlay), findsOneWidget);
      expect(find.text('Mendengarkan...'), findsOneWidget);

      // Emit final transcript in new recording session
      voiceService.emit(
        const VoiceInputEvent(
          finalTranscript: 'Kerjakan LKS Matematika besok jam 8 malam mendesak',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(AddEditTaskSheet), findsOneWidget);
      expect(find.text('Kerjakan LKS Matematika'), findsOneWidget);

      // Save task to repository
      final saveBtn = find.text('Simpan Tugas');
      await tester.ensureVisible(saveBtn);
      await tester.pump();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final tasks = await db.select(db.tasksTable).get();
      expect(tasks.length, 1);
      expect(tasks.first.title, 'Kerjakan LKS Matematika');
      expect(tasks.first.priority, Priority.urgent.index);
      expect(tasks.first.dueAt, isNotNull);
      expect(tasks.first.reminderOffsetMinutes, 15);

      await cleanUp(tester);
    });

    testWidgets(
        'accumulates multi-segment English speech across pauses and does not auto-finalize filler-only phrases',
        (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump(const Duration(milliseconds: 100));

      // Open Voice overlay (defaults to strict BCP-47 id-ID)
      await tester.tap(find.byType(AddButton));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('action-hub-voice-to-task')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(voiceService.startedLocales, ['id-ID']);

      // Toggle to strict BCP-47 en-US
      await tester.tap(find.byKey(const ValueKey('voice-locale-toggle')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(voiceService.startedLocales, ['id-ID', 'en-US']);
      expect(find.text('EN · English'), findsOneWidget);

      // Emit filler-only finalized segment ("remind me") and wait > 4.5s
      voiceService.emit(const VoiceInputEvent(finalizedSegment: 'remind me'));
      await tester.pump(const Duration(milliseconds: 4500));
      await tester.pump();

      // Overlay must remain open and listening without premature finalize
      expect(find.byType(VoiceToTaskOverlay), findsOneWidget);
      expect(find.byType(AddEditTaskSheet), findsNothing);
      expect(find.text('Listening...'), findsOneWidget);
      expect(find.text('remind me'), findsOneWidget);

      // Emit continuation partial + finalized segment
      voiceService.emit(
        const VoiceInputEvent(partialTranscript: 'tomorrow at 7am'),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('remind me tomorrow at 7am'), findsOneWidget);

      voiceService.emit(
        const VoiceInputEvent(finalizedSegment: 'tomorrow at 7am study RPL'),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('remind me tomorrow at 7am study RPL'), findsOneWidget);

      // Wait full 3.5s silence window -> auto-finalizes into Confirmation Sheet
      await tester.pump(const Duration(milliseconds: 3600));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(AddEditTaskSheet), findsOneWidget);
      expect(find.text('Study RPL'), findsOneWidget);
      expect(
        find.text('"remind me tomorrow at 7am study RPL"'),
        findsOneWidget,
      );

      await cleanUp(tester);
    });

    testWidgets(
        'holds Indonesian filler-only transcript open and supports instant manual Confirm button',
        (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byType(AddButton));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('action-hub-voice-to-task')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      // Indonesian filler-only segment stays open even after 5 seconds
      voiceService.emit(
        const VoiceInputEvent(finalizedSegment: 'tolong ingatkan'),
      );
      await tester.pump(const Duration(milliseconds: 5000));
      await tester.pump();
      expect(find.byType(VoiceToTaskOverlay), findsOneWidget);
      expect(find.byType(AddEditTaskSheet), findsNothing);

      // Add real content and immediately tap Confirm without waiting 3.5s
      voiceService.emit(
        const VoiceInputEvent(partialTranscript: 'beli buku tulis'),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('tolong ingatkan beli buku tulis'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('voice-confirm-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(AddEditTaskSheet), findsOneWidget);
      expect(find.text('Beli buku tulis'), findsOneWidget);

      await cleanUp(tester);
    });

    testWidgets(
        'deduplicates overlapping English replay and degrades calmly to paused when mid-sentence error fires',
        (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byType(AddButton));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('action-hub-voice-to-task')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      // Switch to EN
      await tester.tap(find.byKey(const ValueKey('voice-locale-toggle')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Listening...'), findsOneWidget);

      // Segment 1 + overlapping expanded Segment 2 must merge without duplication
      voiceService.emit(const VoiceInputEvent(finalizedSegment: 'Create a test'));
      await tester.pump(const Duration(milliseconds: 100));
      voiceService.emit(
        const VoiceInputEvent(
          finalizedSegment: 'create a test in English assignment due tomorrow',
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text('Create a test in English assignment due tomorrow'),
        findsOneWidget,
      );

      // Mid-sentence error after usable text degrades calmly to Paused (no error wall, no ElevatedButton)
      voiceService.emit(
        const VoiceInputEvent(
          status: VoiceSessionStatus.error,
          errorMessage: 'Voice service paused momentarily.',
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Paused · Tap ✓ or mic'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-helper-message')), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(
        find.text('Create a test in English assignment due tomorrow'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('voice-confirm-button')), findsOneWidget);

      // Tapping bottom mic resumes listening cleanly instead of muting
      final startsBeforeResume = voiceService.startedLocales.length;
      await tester.tap(find.byKey(const ValueKey('voice-mute-button')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(voiceService.startedLocales.length, startsBeforeResume + 1);
      expect(find.text('Listening...'), findsOneWidget);

      // Confirm opens sheet with deduplicated raw transcript
      await tester.tap(find.byKey(const ValueKey('voice-confirm-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(AddEditTaskSheet), findsOneWidget);
      expect(
        find.text('"Create a test in English assignment due tomorrow"'),
        findsOneWidget,
      );

      await cleanUp(tester);
    });

    testWidgets(
        'renders minimalist sans-serif language-consistent helper copy on empty error and retries via mic button',
        (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byType(AddButton));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('action-hub-voice-to-task')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      const idErrorText =
          'Koneksi jaringan terputus. Periksa internet lalu ketuk mikrofon.';
      voiceService.emit(
        const VoiceInputEvent(
          status: VoiceSessionStatus.error,
          errorMessage: idErrorText,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Minimalist Indonesian UI: no redundant ElevatedButton, calm Inter sans-serif text
      expect(find.text('Ketuk mikrofon untuk coba lagi'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
      final helperFinder = find.byKey(const ValueKey('voice-helper-message'));
      expect(helperFinder, findsOneWidget);
      expect(find.text(idErrorText), findsOneWidget);
      final helperWidget = tester.widget<Text>(helperFinder);
      expect(helperWidget.style?.fontFamily, 'Inter');

      // Tapping bottom mic button retries capture cleanly
      final startsBeforeRetry = voiceService.startedLocales.length;
      await tester.tap(find.byKey(const ValueKey('voice-mute-button')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(voiceService.startedLocales.length, startsBeforeRetry + 1);
      expect(find.text('Mendengarkan...'), findsOneWidget);

      // Switch to EN and verify English error UI stays 100% English
      await tester.tap(find.byKey(const ValueKey('voice-locale-toggle')));
      await tester.pump(const Duration(milliseconds: 100));
      const enErrorText =
          'Voice service paused momentarily. Tap the mic to continue.';
      voiceService.emit(
        const VoiceInputEvent(
          status: VoiceSessionStatus.error,
          errorMessage: enErrorText,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Tap mic to try again'), findsOneWidget);
      expect(find.text(enErrorText), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);

      await tester.tap(find.byKey(const ValueKey('voice-close-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await cleanUp(tester);
    });
  });
}
