import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Guided Android Focus Mode permission setup sheet.
///
/// Checks Usage Access, Overlay, Notifications, Exact Alarms, Unrestricted
/// Battery, and conditional Xiaomi/HyperOS background permissions, refreshing
/// live whenever the user returns from Android Settings.
class FocusPermissionSetupSheet extends ConsumerStatefulWidget {
  const FocusPermissionSetupSheet({super.key});

  /// Presents the guided setup sheet. Returns `true` when all mandatory
  /// permissions are ready, or `false`/`null` when dismissed via "Later" or back.
  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      useSafeArea: true,
      builder: (_) => const FocusPermissionSetupSheet(),
    );
  }

  @override
  ConsumerState<FocusPermissionSetupSheet> createState() =>
      _FocusPermissionSetupSheetState();
}

class _FocusPermissionSetupSheetState
    extends ConsumerState<FocusPermissionSetupSheet>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(
        ref.read(focusControllerProvider.notifier).refreshCapabilities(),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _enableNotifications() async {
    await ref.read(notificationServiceProvider).requestPermissionsContextually();
    final updated =
        await ref.read(focusControllerProvider.notifier).refreshCapabilities();
    if (!updated.hasNotificationPermission) {
      await ref
          .read(focusPlatformBridgeProvider)
          .openAppNotificationSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final reduceGlass = ref.watch(settingsProvider).reduceGlass;
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final controllerState = ref.watch(focusControllerProvider);
    final caps = controllerState.capabilities;
    final bridge = ref.read(focusPlatformBridgeProvider);
    final total = controllerState.totalSetupStepCount;
    final granted = controllerState.grantedSetupStepCount;
    final isComplete = controllerState.isAndroidSetupComplete;
    final progressValue =
        total > 0 ? (granted / total).clamp(0.0, 1.0) : 1.0;

    return FractionallySizedBox(
      heightFactor: 0.86,
      child: GlassSurface(
        variant: GlassVariant.sheet,
        reduceGlass: reduceGlass,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: inkMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header + progress pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isComplete) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 2, right: 10),
                    child: Icon(
                      PhosphorIconsFill.checkCircle,
                      size: 26,
                      color: AppColors.subjectSage,
                    ),
                  ),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isComplete ? 'All set!' : 'Permissions Needed',
                        style: AppTextTheme.title(color: ink),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isComplete
                            ? 'Focus Mode is ready to block distracting apps automatically.'
                            : 'Humint works 100% offline. These permissions stay on your device.',
                        style: AppTextTheme.body(color: inkMuted)
                            .copyWith(fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
                if (total > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: (isComplete
                              ? AppColors.subjectSage
                              : AppColors.ember)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$granted of $total ready',
                      style: AppTextTheme.meta(
                        color:
                            isComplete ? AppColors.subjectSage : AppColors.ember,
                      ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 5,
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08),
                color: isComplete ? AppColors.subjectSage : AppColors.ember,
              ),
            ),
            const SizedBox(height: 14),

            // Checklist items
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PermissionChecklistTile(
                      key: const ValueKey('perm-step-usage-access'),
                      icon: PhosphorIconsFill.eye,
                      title: 'Usage Access',
                      description: 'Detects when a blocked app is opened.',
                      isGranted: caps.hasUsageAccessPermission,
                      actionLabel: 'Enable',
                      isDark: isDark,
                      ink: ink,
                      inkMuted: inkMuted,
                      disableAnimations: disableAnimations,
                      onTap: bridge.requestUsageAccessPermission,
                    ),
                    const SizedBox(height: 10),
                    _PermissionChecklistTile(
                      key: const ValueKey('perm-step-overlay'),
                      icon: PhosphorIconsFill.browsers,
                      title: 'Display Over Other Apps',
                      description:
                          'Shows the block screen immediately over restricted apps.',
                      isGranted: caps.hasOverlayPermission,
                      actionLabel: 'Enable',
                      isDark: isDark,
                      ink: ink,
                      inkMuted: inkMuted,
                      disableAnimations: disableAnimations,
                      onTap: bridge.requestOverlayPermission,
                    ),
                    const SizedBox(height: 10),
                    _PermissionChecklistTile(
                      key: const ValueKey('perm-step-notifications'),
                      icon: PhosphorIconsFill.bellRinging,
                      title: 'Notifications',
                      description:
                          'Keeps Focus Mode active and notifies you about sessions.',
                      isGranted: caps.hasNotificationPermission,
                      actionLabel: 'Enable',
                      isDark: isDark,
                      ink: ink,
                      inkMuted: inkMuted,
                      disableAnimations: disableAnimations,
                      onTap: _enableNotifications,
                    ),
                    const SizedBox(height: 10),
                    _PermissionChecklistTile(
                      key: const ValueKey('perm-step-exact-alarm'),
                      icon: PhosphorIconsFill.alarm,
                      title: 'Alarms & Reminders',
                      description:
                          'Starts and ends your scheduled focus sessions on time.',
                      isGranted: caps.hasExactAlarmPermission,
                      actionLabel: 'Enable',
                      isDark: isDark,
                      ink: ink,
                      inkMuted: inkMuted,
                      disableAnimations: disableAnimations,
                      onTap: bridge.requestExactAlarmPermission,
                    ),
                    const SizedBox(height: 10),
                    _PermissionChecklistTile(
                      key: const ValueKey('perm-step-battery'),
                      icon: PhosphorIconsFill.batteryCharging,
                      title: 'Unrestricted Battery',
                      description:
                          'Prevents Android from stopping Focus Mode in the background.',
                      isGranted: caps.isIgnoringBatteryOptimizations,
                      actionLabel: 'Enable',
                      isDark: isDark,
                      ink: ink,
                      inkMuted: inkMuted,
                      disableAnimations: disableAnimations,
                      onTap: bridge.requestIgnoreBatteryOptimizations,
                    ),
                    if (caps.isXiaomiHyperOs) ...[
                      const SizedBox(height: 10),
                      _HyperOsChecklistTile(
                        isConfirmed: controllerState.hyperOsBackgroundConfirmed,
                        isDark: isDark,
                        ink: ink,
                        inkMuted: inkMuted,
                        disableAnimations: disableAnimations,
                        onOpenSettings: bridge.openOemBackgroundSettings,
                        onConfirmedChanged: (checked) {
                          unawaited(
                            ref
                                .read(focusControllerProvider.notifier)
                                .setHyperOsBackgroundConfirmed(checked),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Footer button
            if (isComplete)
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  key: const ValueKey('focus-permission-continue-btn'),
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ember,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Continue to Focus Mode'),
                ),
              )
            else
              SizedBox(
                height: 46,
                child: OutlinedButton(
                  key: const ValueKey('focus-permission-later-btn'),
                  onPressed: () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: inkMuted,
                    side: BorderSide(
                      color: inkMuted.withValues(alpha: 0.30),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Later'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PermissionChecklistTile extends StatelessWidget {
  const _PermissionChecklistTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.isGranted,
    required this.actionLabel,
    required this.isDark,
    required this.ink,
    required this.inkMuted,
    required this.disableAnimations,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isGranted;
  final String actionLabel;
  final bool isDark;
  final Color ink;
  final Color inkMuted;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = isGranted ? AppColors.subjectSage : AppColors.ember;

    return AnimatedContainer(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isGranted
            ? AppColors.subjectSage.withValues(alpha: isDark ? 0.12 : 0.09)
            : (isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.035)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isGranted
              ? AppColors.subjectSage.withValues(alpha: 0.40)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.black.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextTheme.taskTitle(color: ink).copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTextTheme.meta(color: inkMuted).copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (isGranted)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                PhosphorIconsFill.checkCircle,
                size: 22,
                color: AppColors.subjectSage,
              ),
            )
          else
            SizedBox(
              height: 40,
              child: ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.ember,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: AppTextTheme.label(color: Colors.white).copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HyperOsChecklistTile extends StatelessWidget {
  const _HyperOsChecklistTile({
    required this.isConfirmed,
    required this.isDark,
    required this.ink,
    required this.inkMuted,
    required this.disableAnimations,
    required this.onOpenSettings,
    required this.onConfirmedChanged,
  });

  final bool isConfirmed;
  final bool isDark;
  final Color ink;
  final Color inkMuted;
  final bool disableAnimations;
  final VoidCallback onOpenSettings;
  final ValueChanged<bool> onConfirmedChanged;

  @override
  Widget build(BuildContext context) {
    final statusColor = isConfirmed ? AppColors.subjectSage : AppColors.ember;

    return AnimatedContainer(
      key: const ValueKey('perm-step-hyperos'),
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: isConfirmed
            ? AppColors.subjectSage.withValues(alpha: isDark ? 0.12 : 0.09)
            : (isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.035)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isConfirmed
              ? AppColors.subjectSage.withValues(alpha: 0.40)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.black.withValues(alpha: 0.08)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  PhosphorIconsFill.shieldWarning,
                  size: 20,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HyperOS / MIUI Background Access',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextTheme.taskTitle(color: ink).copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Enable Autostart & 'Display pop-up windows while running in the background' so HyperOS doesn't block Humint.",
                      style: AppTextTheme.meta(color: inkMuted)
                          .copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 40,
                child: OutlinedButton(
                  onPressed: onOpenSettings,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ember,
                    side: BorderSide(
                      color: AppColors.ember.withValues(alpha: 0.55),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Open Settings'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () => onConfirmedChanged(!isConfirmed),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      key: const ValueKey('focus-hyperos-confirm-checkbox'),
                      value: isConfirmed,
                      activeColor: AppColors.subjectSage,
                      onChanged: (v) => onConfirmedChanged(v ?? false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "I've turned this on",
                      style: AppTextTheme.label(color: ink),
                    ),
                  ),
                  if (isConfirmed)
                    const Icon(
                      PhosphorIconsFill.checkCircle,
                      size: 18,
                      color: AppColors.subjectSage,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
