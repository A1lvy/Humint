import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';

/// Pure-Dart policy resolver for Focus Mode app blocking & exceptions.
///
/// Precedence (highest to lowest):
/// 1. System-safe packages (Humint itself, phone/dialer, emergency, system UI, settings)
/// 2. Explicit allowed exceptions (schedule-level + global allowed rules)
/// 3. Blocked packages (schedule-level + global blocked rules)
abstract final class FocusBlockPolicy {
  /// Core packages that are NEVER blocked to prevent locking the user out
  /// of Humint, phone calls, emergency services, or device settings.
  static const Set<String> alwaysAllowedPackages = {
    'com.humint.app',
    'com.android.dialer',
    'com.google.android.dialer',
    'com.samsung.android.dialer',
    'com.android.phone',
    'com.android.server.telecom',
    'com.android.incallui',
    'com.samsung.android.incallui',
    'com.android.emergency',
    'com.android.systemui',
    'com.android.settings',
    'com.android.packageinstaller',
    'com.google.android.packageinstaller',
    'com.android.permissioncontroller',
    'com.google.android.permissioncontroller',
    'com.miui.securitycenter',
    'com.lbe.security.miui',
    'com.miui.home',
    'com.mi.android.globallauncher',
    'com.apple.mobilephone',
    'com.apple.Preferences',
  };

  /// Regional package IDs representing the same user-facing app (e.g. TikTok
  /// US/EU vs Indonesia/SEA builds).
  static const List<Set<String>> packageAliasGroups = [
    {
      'com.zhiliaoapp.musically',
      'com.ss.android.ugc.trill',
      'com.zhiliaoapp.musically.go',
    },
  ];

  static String normalizePackageId(String packageId) =>
      packageId.trim().toLowerCase();

  static Set<String> _expandAliases(Set<String> normalizedPackages) {
    if (normalizedPackages.isEmpty) return const {};
    final expanded = <String>{...normalizedPackages};
    for (final pkg in normalizedPackages) {
      for (final group in packageAliasGroups) {
        if (group.contains(pkg)) {
          expanded.addAll(group);
        }
      }
    }
    return expanded;
  }

  /// Returns `true` when [packageId] is an essential system or Humint package.
  static bool isSystemSafePackage(String packageId) {
    final normalized = packageId.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    if (alwaysAllowedPackages.contains(normalized)) return true;
    if (normalized.contains('launcher') ||
        normalized.contains('dialer') ||
        normalized.contains('incallui') ||
        normalized.contains('emergency') ||
        normalized.contains('inputmethod') ||
        normalized.contains('permissioncontroller')) {
      return true;
    }
    return false;
  }

  /// Resolves all explicitly allowed exception packages (global + schedule).
  static Set<String> effectiveAllowedExceptions({
    FocusSchedule? schedule,
    required List<FocusAppRule> globalRules,
  }) {
    final allowed = <String>{};
    for (final rule in globalRules) {
      if (rule.isAllowedException) {
        final id = normalizePackageId(rule.packageId);
        if (id.isNotEmpty) allowed.add(id);
      }
    }
    if (schedule != null) {
      for (final id in schedule.allowedPackages) {
        final trimmed = normalizePackageId(id);
        if (trimmed.isNotEmpty) allowed.add(trimmed);
      }
    }
    return allowed;
  }

  /// Resolves the effective blocked packages after subtracting system-safe
  /// packages and allowed exceptions.
  static Set<String> effectiveBlockedPackages({
    FocusSchedule? schedule,
    required List<FocusAppRule> globalRules,
  }) {
    final blocked = <String>{};
    for (final rule in globalRules) {
      if (rule.isBlocked) {
        final id = normalizePackageId(rule.packageId);
        if (id.isNotEmpty) blocked.add(id);
      }
    }
    if (schedule != null) {
      for (final id in schedule.blockedPackages) {
        final trimmed = normalizePackageId(id);
        if (trimmed.isNotEmpty) blocked.add(trimmed);
      }
    }

    final allowed = _expandAliases(
      effectiveAllowedExceptions(
        schedule: schedule,
        globalRules: globalRules,
      ),
    );

    blocked.removeWhere(
      (pkg) => isSystemSafePackage(pkg) || allowed.contains(pkg),
    );
    return blocked;
  }

  /// Evaluates whether [packageId] should be blocked under the active policy,
  /// including regional package aliases such as TikTok SEA/ID.
  static bool shouldBlockPackage(
    String packageId, {
    FocusSchedule? schedule,
    required List<FocusAppRule> globalRules,
  }) {
    final normalized = normalizePackageId(packageId);
    if (isSystemSafePackage(normalized)) return false;
    final allowed = _expandAliases(
      effectiveAllowedExceptions(
        schedule: schedule,
        globalRules: globalRules,
      ),
    );
    if (allowed.contains(normalized)) return false;
    final blocked = _expandAliases(
      effectiveBlockedPackages(
        schedule: schedule,
        globalRules: globalRules,
      ),
    );
    return blocked.contains(normalized);
  }
}
