import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/notifications/notification_service.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/settings/data/package_info_provider.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:share_plus/share_plus.dart';

/// Provider resolving current OS notification and exact-alarm permission status.
final notificationPermissionStatusProvider =
    FutureProvider.autoDispose<NotificationPermissionStatus>((ref) {
  return ref.watch(notificationServiceProvider).getPermissionStatus();
});

/// Comprehensive settings and configuration screen for Humint.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    try {
      final taskRepo = ref.read(taskRepositoryProvider);
      final jsonList = await taskRepo.exportToJson();

      final jsonString = const JsonEncoder.withIndent('  ').convert({
        'version': 1,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'appName': 'Humint',
        'data': jsonList,
      });

      final nowStr = DateTime.now().toIso8601String().substring(0, 10);
      final fileName = 'humint_cadangan_$nowStr.json';

      Rect? shareOrigin;
      if (context.mounted) {
        final renderObject = context.findRenderObject();
        if (renderObject is RenderBox && renderObject.hasSize) {
          final size = renderObject.size;
          if (!size.isEmpty) {
            shareOrigin = renderObject.localToGlobal(Offset.zero) & size;
          }
        }
      }

      await Share.share(
        jsonString,
        subject: fileName,
        sharePositionOrigin: shareOrigin,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                const Text('Cadangan data berhasil disiapkan untuk dibagikan'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengekspor data: $e'),
            backgroundColor: AppColors.ember,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final packageInfo = ref.watch(appPackageInfoProvider).valueOrNull;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16.0),

              // ── Header Bar ──────────────────────────────────────────────
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      PhosphorIconsRegular.arrowLeft,
                      color: ink,
                      size: 22,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Kembali',
                  ),
                  const SizedBox(width: 16.0),
                  Text(
                    'Pengaturan',
                    style: AppTextTheme.title(color: ink),
                  ),
                ],
              ),
              const SizedBox(height: 24.0),

              // ── Section 1: Tampilan & Tema ──────────────────────────────
              _buildSectionHeader('TAMPILAN & TEMA', inkMuted),
              const SizedBox(height: 10.0),
              _buildThemeSelector(
                  context, ref, settings.themeMode, isDark, ink, inkMuted),
              const SizedBox(height: 12.0),
              _buildReduceGlassTile(
                  ref, settings.reduceGlass, isDark, ink, inkMuted),
              const SizedBox(height: 28.0),

              // ── Section 2: Notifikasi & Pengingat ───────────────────────
              _buildSectionHeader('NOTIFIKASI & PENGINGAT', inkMuted),
              const SizedBox(height: 10.0),
              _buildNotificationSection(
                context,
                ref,
                settings,
                isDark,
                ink,
                inkMuted,
              ),
              const SizedBox(height: 28.0),

              // ── Section 3: Akademik ─────────────────────────────────────
              _buildSectionHeader('AKADEMIK', inkMuted),
              const SizedBox(height: 10.0),
              _buildActionTile(
                icon: PhosphorIconsRegular.graduationCap,
                iconColor: AppColors.subjectSky,
                title: 'Kelola Mata Pelajaran',
                subtitle: 'Tambah, ubah nama, atur urutan, atau arsipkan',
                isDark: isDark,
                ink: ink,
                inkMuted: inkMuted,
                onTap: () => context.push(AppRoutes.subjects),
              ),
              const SizedBox(height: 12.0),
              Builder(
                builder: (_) {
                  final isIos = defaultTargetPlatform == TargetPlatform.iOS;
                  return _buildActionTile(
                    icon: PhosphorIconsRegular.shieldCheck,
                    iconColor: AppColors.ember,
                    title: isIos
                        ? 'Mode Fokus Terpandu'
                        : 'Mode Fokus & Blokir Aplikasi',
                    subtitle: isIos
                        ? 'Atur jadwal belajar otomatis & pengingat fokus'
                        : 'Atur jadwal belajar otomatis, aplikasi diblokir & pengecualian',
                    isDark: isDark,
                    ink: ink,
                    inkMuted: inkMuted,
                    onTap: () => context.push(AppRoutes.focus),
                  );
                },
              ),
              const SizedBox(height: 28.0),

              // ── Section 3: Data & Cadangan ──────────────────────────────
              _buildSectionHeader('DATA & CADANGAN', inkMuted),
              const SizedBox(height: 10.0),
              _buildActionTile(
                icon: PhosphorIconsRegular.export,
                iconColor: AppColors.subjectSage,
                title: 'Ekspor Cadangan (JSON)',
                subtitle:
                    'Simpan seluruh tugas dan mata pelajaran ke berkas JSON',
                isDark: isDark,
                ink: ink,
                inkMuted: inkMuted,
                onTap: () => _exportBackup(context, ref),
              ),
              const SizedBox(height: 28.0),

              // ── Section 4: Tentang Humint ───────────────────────────────
              _buildSectionHeader('TENTANG HUMINT', inkMuted),
              const SizedBox(height: 10.0),
              _buildAboutCard(context, isDark, ink, inkMuted, packageInfo),
              const SizedBox(height: 48.0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationSection(
    BuildContext context,
    WidgetRef ref,
    SettingsState settings,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    final permAsync = ref.watch(notificationPermissionStatusProvider);
    final perm = permAsync.valueOrNull;
    final bool notificationsGranted = perm?.notificationsEnabled ?? false;
    final bool exactGranted = perm?.exactAlarmsAllowed ?? true;

    const defaultOptions = [
      (label: 'Tidak ada', value: null),
      (label: '1 jam', value: 60),
      (label: '3 jam', value: 180),
      (label: '1 hari', value: 1440),
    ];

    return Column(
      children: [
        GlassSurface(
          variant: GlassVariant.card,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      color: (notificationsGranted
                              ? AppColors.subjectSage
                              : AppColors.ember)
                          .withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      notificationsGranted
                          ? PhosphorIconsFill.bellRinging
                          : PhosphorIconsRegular.bellSlash,
                      size: 20,
                      color: notificationsGranted
                          ? AppColors.subjectSage
                          : AppColors.ember,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notificationsGranted
                              ? 'Izin Notifikasi Aktif'
                              : 'Izin Notifikasi Belum Aktif',
                          style: AppTextTheme.taskTitle(color: ink)
                              .copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          notificationsGranted
                              ? (exactGranted
                                  ? 'Alarm tepat waktu siap berjalan.'
                                  : 'Alarm tepat waktu belum diizinkan (mode hemat aktif).')
                              : 'Aktifkan agar pengingat tugas dan Mode Fokus dapat muncul.',
                          style: AppTextTheme.meta(color: inkMuted)
                              .copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12.0),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final notif = ref.read(notificationServiceProvider);
                        if (!notificationsGranted) {
                          final ok =
                              await notif.requestPermissionsContextually();
                          ref.invalidate(notificationPermissionStatusProvider);
                          if (!ok) {
                            await ref
                                .read(focusPlatformBridgeProvider)
                                .openAppNotificationSettings();
                          }
                        } else {
                          await ref
                              .read(focusPlatformBridgeProvider)
                              .openAppNotificationSettings();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: BorderSide(color: inkMuted.withValues(alpha: 0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        notificationsGranted ? 'Pengaturan OS' : 'Aktifkan',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final notif = ref.read(notificationServiceProvider);
                        await notif.requestPermissionsContextually();
                        await notif.sendTestNotification();
                        ref.invalidate(notificationPermissionStatusProvider);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Notifikasi uji dikirim'),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ember,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Uji Notifikasi'),
                    ),
                  ),
                ],
              ),
              if (notificationsGranted && !exactGranted) ...[
                const SizedBox(height: 10.0),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref
                          .read(focusPlatformBridgeProvider)
                          .requestExactAlarmPermission();
                      ref.invalidate(notificationPermissionStatusProvider);
                    },
                    icon: const Icon(
                      PhosphorIconsRegular.alarm,
                      size: 16,
                      color: AppColors.ember,
                    ),
                    label: const Text('Izinkan Alarm Tepat Waktu'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ember,
                      side: BorderSide(
                        color: AppColors.ember.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12.0),
        GlassSurface(
          variant: GlassVariant.card,
          padding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengingat Tugas',
                          style: AppTextTheme.taskTitle(color: ink)
                              .copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          'Kirim notifikasi sebelum tenggat tugas tiba.',
                          style: AppTextTheme.meta(color: inkMuted)
                              .copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: settings.remindersEnabled,
                    activeTrackColor: AppColors.ember,
                    onChanged: (val) async {
                      await ref
                          .read(settingsProvider.notifier)
                          .setRemindersEnabled(val);
                      final notif = ref.read(notificationServiceProvider);
                      notif.remindersEnabled = val;
                      final pending = await ref
                          .read(taskRepositoryProvider)
                          .getPendingReminders();
                      if (val) {
                        await notif.requestPermissionsContextually();
                        final subjects =
                            await ref.read(subjectRepositoryProvider).watchAll().first;
                        final subjectNames = {
                          for (final s in subjects) s.id: s.name,
                        };
                        await notif.reschedulePendingTasks(
                          pending,
                          subjectNames: subjectNames,
                        );
                      } else {
                        await notif.cancelAllTaskReminders(pending);
                      }
                      ref.invalidate(notificationPermissionStatusProvider);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12.0),
              Text(
                'Pengingat Default',
                style: AppTextTheme.label(color: inkMuted),
              ),
              const SizedBox(height: 8.0),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: defaultOptions.map((opt) {
                    final selected =
                        settings.defaultReminderOffsetMinutes == opt.value;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: InkWell(
                        onTap: () {
                          unawaited(
                            ref
                                .read(settingsProvider.notifier)
                                .setDefaultReminderOffset(opt.value),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.ember.withValues(alpha: 0.15)
                                : (isDark
                                    ? const Color(0x0FFFFFFF)
                                    : const Color(0x0A000000)),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppColors.ember
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            opt.label,
                            style: AppTextTheme.label(
                              color: selected ? AppColors.ember : ink,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12.0),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifikasi Mode Fokus',
                          style: AppTextTheme.taskTitle(color: ink)
                              .copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          'Pengingat menjelang mulai, saat mulai, dan selesai sesi.',
                          style: AppTextTheme.meta(color: inkMuted)
                              .copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: settings.focusNotificationsEnabled,
                    activeTrackColor: AppColors.ember,
                    onChanged: (val) async {
                      await ref
                          .read(settingsProvider.notifier)
                          .setFocusNotificationsEnabled(val);
                      ref
                          .read(notificationServiceProvider)
                          .focusNotificationsEnabled = val;
                      unawaited(
                        ref
                            .read(focusControllerProvider.notifier)
                            .syncEverything(),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, Color inkMuted) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0),
      child: Text(
        title,
        style: AppTextTheme.overline(color: inkMuted),
      ),
    );
  }

  Widget _buildThemeSelector(
    BuildContext context,
    WidgetRef ref,
    ThemeMode currentMode,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(PhosphorIconsRegular.paintBrushBroad,
                  size: 18, color: AppColors.ember),
              const SizedBox(width: 8.0),
              Text(
                'Mode Tema',
                style:
                    AppTextTheme.taskTitle(color: ink).copyWith(fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          Row(
            children: [
              _ThemeOptionButton(
                label: 'Sistem',
                icon: PhosphorIconsRegular.deviceMobile,
                isSelected: currentMode == ThemeMode.system,
                isDark: isDark,
                ink: ink,
                onTap: () => ref
                    .read(settingsProvider.notifier)
                    .setThemeMode(ThemeMode.system),
              ),
              const SizedBox(width: 8.0),
              _ThemeOptionButton(
                label: 'Terang',
                icon: PhosphorIconsRegular.sun,
                isSelected: currentMode == ThemeMode.light,
                isDark: isDark,
                ink: ink,
                onTap: () => ref
                    .read(settingsProvider.notifier)
                    .setThemeMode(ThemeMode.light),
              ),
              const SizedBox(width: 8.0),
              _ThemeOptionButton(
                label: 'Gelap',
                icon: PhosphorIconsRegular.moon,
                isSelected: currentMode == ThemeMode.dark,
                isDark: isDark,
                ink: ink,
                onTap: () => ref
                    .read(settingsProvider.notifier)
                    .setThemeMode(ThemeMode.dark),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReduceGlassTile(
    WidgetRef ref,
    bool reduceGlass,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: (reduceGlass ? AppColors.ember : inkMuted)
                  .withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIconsRegular.dropHalfBottom,
              size: 20,
              color: reduceGlass ? AppColors.ember : inkMuted,
            ),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kurangi efek kaca',
                  style:
                      AppTextTheme.taskTitle(color: ink).copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2.0),
                Text(
                  'Ganti efek blur kaca dengan latar polos semi-transparan untuk efisiensi baterai & performa.',
                  style:
                      AppTextTheme.meta(color: inkMuted).copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          Switch.adaptive(
            value: reduceGlass,
            activeTrackColor: AppColors.ember,
            onChanged: (val) {
              ref.read(settingsProvider.notifier).setReduceGlass(val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool isDark,
    required Color ink,
    required Color inkMuted,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22.0),
        child: GlassSurface(
          variant: GlassVariant.card,
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 14.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextTheme.taskTitle(color: ink)
                          .copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      subtitle,
                      style: AppTextTheme.meta(color: inkMuted)
                          .copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 18,
                color: inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAboutCard(
    BuildContext context,
    bool isDark,
    Color ink,
    Color inkMuted,
    AppPackageInfo? packageInfo,
  ) {
    final badgeFill =
        isDark ? const Color(0x1AFFFFFF) : const Color(0x0F000000);

    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'HUMINT',
                style: AppTextTheme.title(color: ink).copyWith(
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6.0),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.ember,
                  shape: BoxShape.circle,
                ),
              ),
              const Spacer(),
              if (packageInfo != null && packageInfo.hasVersion)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8.0, vertical: 3.0),
                  decoration: BoxDecoration(
                    color: badgeFill,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    packageInfo.displayVersion,
                    style: AppTextTheme.meta(color: inkMuted)
                        .copyWith(fontSize: 11),
                  ),
                ),
              if (packageInfo != null && packageInfo.hasBuildNumber) ...[
                const SizedBox(width: 6.0),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8.0, vertical: 3.0),
                  decoration: BoxDecoration(
                    color: badgeFill,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    packageInfo.displayBuild,
                    style: AppTextTheme.meta(color: inkMuted)
                        .copyWith(fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12.0),
          Text(
            'Aplikasi produktivitas akademik offline-first yang dirancang khusus untuk siswa Sekolah Menengah Kejuruan (SMK) di Indonesia. Membantu mengelola proyek kejuruan, tenggat waktu, dan kebiasaan belajar harian secara terstruktur tanpa distraksi.',
            style: AppTextTheme.body(color: inkMuted).copyWith(
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16.0),
          GestureDetector(
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Humint',
              applicationVersion: (packageInfo != null &&
                      packageInfo.licenseVersion.isNotEmpty)
                  ? packageInfo.licenseVersion
                  : null,
              applicationLegalese:
                  '© 2026 Humint Open Source Project. Berlisensi MIT.',
            ),
            child: Row(
              children: [
                const Icon(
                  PhosphorIconsRegular.shieldCheck,
                  size: 16,
                  color: AppColors.ember,
                ),
                const SizedBox(width: 6.0),
                Text(
                  'Lisensi Sumber Terbuka',
                  style: AppTextTheme.label(color: AppColors.ember).copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionButton extends StatelessWidget {
  const _ThemeOptionButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isDark,
    required this.ink,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isDark;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.ember.withValues(alpha: 0.15)
                : (isDark ? const Color(0x0FFFFFFF) : const Color(0x0A000000)),
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: isSelected ? AppColors.ember : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? AppColors.ember : ink,
              ),
              const SizedBox(height: 4.0),
              Text(
                label,
                style: AppTextTheme.label(
                  color: isSelected ? AppColors.ember : ink,
                ).copyWith(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
