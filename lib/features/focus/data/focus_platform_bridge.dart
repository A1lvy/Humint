import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';

/// Platform-specific Focus Mode and app blocking capabilities.
@immutable
class FocusPlatformCapabilities {
  const FocusPlatformCapabilities({
    required this.supportsSystemAppBlocking,
    required this.supportsInstalledAppsQuery,
    required this.hasUsageAccessPermission,
    required this.hasOverlayPermission,
    required this.hasExactAlarmPermission,
    this.hasNotificationPermission = true,
    this.isIgnoringBatteryOptimizations = true,
    this.isXiaomiHyperOs = false,
    this.deviceManufacturer = '',
    required this.platformMode,
  });

  static const fallback = FocusPlatformCapabilities(
    supportsSystemAppBlocking: false,
    supportsInstalledAppsQuery: false,
    hasUsageAccessPermission: false,
    hasOverlayPermission: false,
    hasExactAlarmPermission: true,
    hasNotificationPermission: true,
    isIgnoringBatteryOptimizations: true,
    isXiaomiHyperOs: false,
    deviceManufacturer: '',
    platformMode: 'guided',
  );

  final bool supportsSystemAppBlocking;
  final bool supportsInstalledAppsQuery;
  final bool hasUsageAccessPermission;
  final bool hasOverlayPermission;
  final bool hasExactAlarmPermission;
  final bool hasNotificationPermission;
  final bool isIgnoringBatteryOptimizations;
  final bool isXiaomiHyperOs;
  final String deviceManufacturer;
  final String platformMode;

  bool get hasAllAndroidBlockingPermissions =>
      !supportsSystemAppBlocking ||
      (hasUsageAccessPermission && hasOverlayPermission);

  bool get hasAllRequiredFocusSetupPermissions =>
      !supportsSystemAppBlocking ||
      (hasUsageAccessPermission &&
          hasOverlayPermission &&
          hasNotificationPermission &&
          hasExactAlarmPermission &&
          isIgnoringBatteryOptimizations);

  factory FocusPlatformCapabilities.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return fallback;
    return FocusPlatformCapabilities(
      supportsSystemAppBlocking: map['supportsSystemAppBlocking'] == true,
      supportsInstalledAppsQuery: map['supportsInstalledAppsQuery'] == true,
      hasUsageAccessPermission: map['hasUsageAccessPermission'] == true,
      hasOverlayPermission: map['hasOverlayPermission'] == true,
      hasExactAlarmPermission: map['hasExactAlarmPermission'] != false,
      hasNotificationPermission: map['hasNotificationPermission'] != false,
      isIgnoringBatteryOptimizations:
          map['isIgnoringBatteryOptimizations'] != false,
      isXiaomiHyperOs: map['isXiaomiHyperOs'] == true,
      deviceManufacturer: (map['deviceManufacturer'] as String?) ?? '',
      platformMode: (map['platformMode'] as String?) ?? 'guided',
    );
  }
}

/// Snapshot of native background focus session state (Android / iOS).
@immutable
class NativeFocusState {
  const NativeFocusState({
    required this.isActive,
    this.sessionId,
    this.scheduleId,
    this.label,
    this.endEpochMs,
    this.blockedAttemptsCount = 0,
    this.wasAutomatic = false,
    this.isEnforcementActive = false,
    this.enforcementError,
    this.endedByAlarm = false,
  });

  static const inactive = NativeFocusState(isActive: false);

  final bool isActive;
  final String? sessionId;
  final String? scheduleId;
  final String? label;
  final int? endEpochMs;
  final int blockedAttemptsCount;
  final bool wasAutomatic;
  final bool isEnforcementActive;
  final String? enforcementError;
  final bool endedByAlarm;

  DateTime? get plannedEndUtc => endEpochMs != null && endEpochMs! > 0
      ? DateTime.fromMillisecondsSinceEpoch(endEpochMs!, isUtc: true)
      : null;

  factory NativeFocusState.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return inactive;
    final rawEnd = map['endEpochMs'];
    final endMs = rawEnd is int ? rawEnd : (rawEnd is num ? rawEnd.toInt() : null);
    final rawAttempts = map['blockedAttemptsCount'];
    final attempts = rawAttempts is int
        ? rawAttempts
        : (rawAttempts is num ? rawAttempts.toInt() : 0);

    return NativeFocusState(
      isActive: map['isActive'] == true,
      sessionId: map['sessionId'] as String?,
      scheduleId: map['scheduleId'] as String?,
      label: map['label'] as String?,
      endEpochMs: endMs,
      blockedAttemptsCount: attempts,
      wasAutomatic: map['wasAutomatic'] == true,
      isEnforcementActive: map['isEnforcementActive'] == true,
      enforcementError: map['enforcementError'] as String?,
      endedByAlarm: map['endedByAlarm'] == true,
    );
  }
}

/// Abstract platform bridge for native Focus Mode & app blocking operations.
abstract class FocusPlatformBridge {
  Future<FocusPlatformCapabilities> getCapabilities();

  Future<List<InstalledAppInfo>> getInstalledApps();

  Future<void> requestUsageAccessPermission();

  Future<void> requestOverlayPermission();

  Future<void> requestExactAlarmPermission();

  Future<void> openAppNotificationSettings();

  Future<void> requestIgnoreBatteryOptimizations();

  Future<void> openOemAutostartSettings();

  Future<void> openOemBackgroundSettings();

  Future<void> syncFocusConfig({
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required List<FocusSchedule> schedules,
    bool focusNotificationsEnabled = true,
    Set<String> dismissedOccurrences = const {},
  });

  Future<void> startNativeBlockingSession({
    required String sessionId,
    String? scheduleId,
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required bool wasAutomatic,
  });

  Future<void> stopNativeBlockingSession();

  Future<bool> ensureNativeEnforcement();

  Future<void> updateNativeBlockingSession({
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
  });

  Future<NativeFocusState> getNativeFocusState();
}

/// MethodChannel implementation backed by Android Kotlin & iOS Swift handlers.
class MethodChannelFocusPlatformBridge implements FocusPlatformBridge {
  const MethodChannelFocusPlatformBridge();

  static const MethodChannel channel =
      MethodChannel('com.humint.app/focus_blocker');

  @override
  Future<FocusPlatformCapabilities> getCapabilities() async {
    if (kIsWeb) return FocusPlatformCapabilities.fallback;
    try {
      final result =
          await channel.invokeMapMethod<String, dynamic>('getCapabilities');
      return FocusPlatformCapabilities.fromMap(result);
    } on MissingPluginException {
      return FocusPlatformCapabilities.fallback;
    } on PlatformException {
      return FocusPlatformCapabilities.fallback;
    }
  }

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async {
    if (kIsWeb) return const [];
    try {
      final result =
          await channel.invokeListMethod<dynamic>('getInstalledApps');
      if (result == null) return const [];
      final apps = <InstalledAppInfo>[];
      for (final item in result) {
        if (item is Map) {
          final packageId = (item['packageId'] as String?)?.trim() ?? '';
          final appName = (item['appName'] as String?)?.trim() ?? '';
          if (packageId.isNotEmpty && appName.isNotEmpty) {
            apps.add(
              InstalledAppInfo(
                packageId: packageId,
                appName: appName,
                category: (item['category'] as String?) ?? 'Aplikasi',
                isSystemApp: item['isSystemApp'] == true,
              ),
            );
          }
        }
      }
      return apps;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<void> requestUsageAccessPermission() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('requestUsageAccessPermission');
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // No-op if OS cannot resolve settings intent.
    }
  }

  @override
  Future<void> requestOverlayPermission() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('requestOverlayPermission');
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // No-op if OS cannot resolve settings intent.
    }
  }

  @override
  Future<void> requestExactAlarmPermission() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('requestExactAlarmPermission');
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // No-op if OS cannot resolve settings intent.
    }
  }

  @override
  Future<void> openAppNotificationSettings() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('openAppNotificationSettings');
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // No-op if OS cannot open settings.
    }
  }

  @override
  Future<void> requestIgnoreBatteryOptimizations() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('requestIgnoreBatteryOptimizations');
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // No-op if OS cannot open battery settings.
    }
  }

  @override
  Future<void> openOemAutostartSettings() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('openOemAutostartSettings');
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // No-op if OEM settings are unavailable.
    }
  }

  @override
  Future<void> openOemBackgroundSettings() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('openOemBackgroundSettings');
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // No-op if OEM settings are unavailable.
    }
  }

  @override
  Future<void> syncFocusConfig({
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
    required List<FocusSchedule> schedules,
    bool focusNotificationsEnabled = true,
    Set<String> dismissedOccurrences = const {},
  }) async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('syncFocusConfig', {
        'blockedPackages': blockedPackages.toList(),
        'allowedPackages': allowedPackages.toList(),
        'focusNotificationsEnabled': focusNotificationsEnabled,
        'dismissedOccurrences': dismissedOccurrences.toList(),
        'schedules': schedules
            .where((s) => !s.isDeleted)
            .map((s) => {
                  'id': s.id,
                  'name': s.name,
                  'daysMask': s.daysMask,
                  'startMinutes': s.startMinutes,
                  'endMinutes': s.endMinutes,
                  'isEnabled': s.isEnabled,
                  'notifyBeforeMinutes': s.notifyBeforeMinutes,
                  'blockedPackages': s.blockedPackages,
                  'allowedPackages': s.allowedPackages,
                })
            .toList(),
      });
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Safe no-op.
    }
  }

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
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('startNativeBlockingSession', {
        'sessionId': sessionId,
        if (scheduleId != null) 'scheduleId': scheduleId,
        'label': label,
        'endEpochMs': endAtUtc.toUtc().millisecondsSinceEpoch,
        'blockedPackages': blockedPackages.toList(),
        'allowedPackages': allowedPackages.toList(),
        'wasAutomatic': wasAutomatic,
      });
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Safe no-op.
    }
  }

  @override
  Future<void> stopNativeBlockingSession() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('stopNativeBlockingSession');
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Safe no-op.
    }
  }

  @override
  Future<bool> ensureNativeEnforcement() async {
    if (kIsWeb) return false;
    try {
      final result =
          await channel.invokeMethod<bool>('ensureNativeEnforcement');
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> updateNativeBlockingSession({
    required String label,
    required DateTime endAtUtc,
    required Set<String> blockedPackages,
    required Set<String> allowedPackages,
  }) async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('updateActiveSession', {
        'label': label,
        'endEpochMs': endAtUtc.toUtc().millisecondsSinceEpoch,
        'blockedPackages': blockedPackages.toList(),
        'allowedPackages': allowedPackages.toList(),
      });
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Safe no-op.
    }
  }

  @override
  Future<NativeFocusState> getNativeFocusState() async {
    if (kIsWeb) return NativeFocusState.inactive;
    try {
      final result =
          await channel.invokeMapMethod<String, dynamic>('getNativeFocusState');
      return NativeFocusState.fromMap(result);
    } on MissingPluginException {
      return NativeFocusState.inactive;
    } on PlatformException {
      return NativeFocusState.inactive;
    }
  }
}
