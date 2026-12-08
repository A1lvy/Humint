import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/focus/data/focus_controller.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/focus/domain/focus_session.dart';
import 'package:humint/features/focus/presentation/widgets/app_rules_sheet.dart';
import 'package:humint/features/focus/presentation/widgets/focus_permission_setup_sheet.dart';
import 'package:humint/features/focus/presentation/widgets/focus_schedule_sheet.dart';
import 'package:humint/features/focus/presentation/widgets/focus_shield_overlay.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Main dashboard for Scheduled Focus Mode & App Blocking (`/focus`).
class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen>
    with WidgetsBindingObserver {
  Timer? _countdownTicker;
  DateTime _now = DateTime.now();
  bool _hasAutoPromptedPermissions = false;
  bool _isPermissionSheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _countdownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref
          .read(focusControllerProvider.notifier)
          .syncEverything(loadApps: true);
      if (mounted) {
        await _maybeAutoShowPermissionSetup();
      }
    });
  }

  Future<void> _maybeAutoShowPermissionSetup() async {
    if (_hasAutoPromptedPermissions || _isPermissionSheetOpen || !mounted) {
      return;
    }
    _hasAutoPromptedPermissions = true;
    final state = ref.read(focusControllerProvider);
    if (state.capabilities.supportsSystemAppBlocking &&
        !state.isAndroidSetupComplete) {
      await _openPermissionSetupSheet();
    }
  }

  Future<bool> _openPermissionSetupSheet() async {
    if (_isPermissionSheetOpen || !mounted) {
      return ref.read(focusControllerProvider).isAndroidSetupComplete;
    }
    _isPermissionSheetOpen = true;
    try {
      final result = await FocusPermissionSetupSheet.show(context);
      if (!mounted) return false;
      return result == true ||
          ref.read(focusControllerProvider).isAndroidSetupComplete;
    } finally {
      _isPermissionSheetOpen = false;
    }
  }

  Future<void> _handleQuickFocusTap(int mins) async {
    final currentState = ref.read(focusControllerProvider);
    if (currentState.capabilities.supportsSystemAppBlocking &&
        !currentState.isAndroidSetupComplete) {
      final ready = await _openPermissionSetupSheet();
      if (!ready || !mounted) return;
    }
    await ref.read(focusControllerProvider.notifier).startManualSession(
          duration: Duration(minutes: mins),
          label: 'Fokus $mins Menit',
        );
  }

  Future<void> _handleScheduleToggle(String scheduleId, bool enable) async {
    if (enable) {
      final currentState = ref.read(focusControllerProvider);
      if (currentState.capabilities.supportsSystemAppBlocking &&
          !currentState.isAndroidSetupComplete) {
        final ready = await _openPermissionSetupSheet();
        if (!ready || !mounted) return;
      }
    }
    await ref
        .read(focusControllerProvider.notifier)
        .toggleSchedule(scheduleId, enable);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(
        ref
            .read(focusControllerProvider.notifier)
            .syncEverything(loadApps: false),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTicker?.cancel();
    super.dispose();
  }

  String _formatRemaining(Duration d) {
    final total = d.inSeconds.clamp(0, 86400);
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:'
          '${m.toString().padLeft(2, '0')}:'
          '${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _confirmStopSession() async {
    final supportsBlocking =
        ref.read(focusControllerProvider).capabilities.supportsSystemAppBlocking;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Akhiri Sesi Fokus?'),
        content: Text(
          supportsBlocking
              ? 'Pemblokiran aplikasi akan dihentikan dan semua aplikasi dibuka kembali.'
              : 'Sesi fokus akan dihentikan lebih awal sebelum waktu target selesai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ember,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Akhiri'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref
          .read(focusControllerProvider.notifier)
          .stopActiveSession(completed: false);
    }
  }

  Future<void> _deleteSchedule(FocusSchedule schedule) async {
    final controller = ref.read(focusControllerProvider.notifier);
    await controller.deleteSchedule(schedule.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Jadwal "${schedule.name}" dihapus'),
        action: SnackBarAction(
          label: 'Batalkan',
          textColor: AppColors.ember,
          onPressed: () {
            unawaited(controller.restoreSchedule(schedule.id));
          },
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final reduceGlass = ref.watch(settingsProvider).reduceGlass;

    final controllerState = ref.watch(focusControllerProvider);
    final supportsBlocking =
        controllerState.capabilities.supportsSystemAppBlocking;
    final activeSession = ref.watch(activeFocusSessionProvider).valueOrNull;
    final schedules = ref.watch(focusSchedulesProvider).valueOrNull ?? const [];
    final rules = ref.watch(focusAppRulesProvider).valueOrNull ?? const [];

    final blockedRules = rules.where((r) => r.isBlocked).toList();
    final allowedRules = rules.where((r) => r.isAllowedException).toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Header ───────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 20, 16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRoutes.home);
                        }
                      },
                      icon: Icon(
                        PhosphorIconsRegular.arrowLeft,
                        color: ink,
                        size: 22,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      tooltip: 'Kembali',
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mode Fokus',
                            style: AppTextTheme.title(color: ink)
                                .copyWith(fontSize: 28),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            supportsBlocking
                                ? 'Jadwal belajar otomatis & blokir aplikasi'
                                : 'Jadwal fokus otomatis & pengingat sesi',
                            style: AppTextTheme.meta(color: inkMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        PhosphorIconsRegular.gearSix,
                        color: inkMuted,
                        size: 22,
                      ),
                      tooltip: 'Pengaturan',
                      onPressed: () => context.push(AppRoutes.settings),
                    ),
                  ],
                ),
              ),
            ),

            // ── Setup Incomplete Warning Banner ──────────────────────────────
            if (controllerState.capabilities.supportsSystemAppBlocking &&
                !controllerState.isAndroidSetupComplete)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: _buildSetupIncompleteBanner(
                    state: controllerState,
                    ink: ink,
                  ),
                ),
              ),

            // ── Active Session or Quick Focus Card ───────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: activeSession != null
                    ? _buildActiveSessionCard(
                        session: activeSession,
                        controllerState: controllerState,
                        blockedCount: blockedRules.length,
                        allowedCount: allowedRules.length,
                        reduceGlass: reduceGlass,
                        isDark: isDark,
                        ink: ink,
                        inkMuted: inkMuted,
                      )
                    : _buildQuickStartCard(
                        schedules: schedules,
                        supportsBlocking: supportsBlocking,
                        reduceGlass: reduceGlass,
                        isDark: isDark,
                        ink: ink,
                        inkMuted: inkMuted,
                      ),
              ),
            ),

            // ── Platform Permission / Mode Card ──────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _buildPlatformStatusCard(
                  state: controllerState,
                  reduceGlass: reduceGlass,
                  ink: ink,
                  inkMuted: inkMuted,
                ),
              ),
            ),

            // ── Schedules Header ─────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'JADWAL FOKUS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextTheme.overline(color: inkMuted),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => FocusScheduleSheet.show(context),
                      icon: const Icon(
                        PhosphorIconsRegular.plus,
                        size: 16,
                        color: AppColors.ember,
                      ),
                      label: Text(
                        'Tambah Jadwal',
                        style: AppTextTheme.label(color: AppColors.ember),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Schedules List ───────────────────────────────────────────────
            if (schedules.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassSurface(
                    variant: GlassVariant.card,
                    reduceGlass: reduceGlass,
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const Icon(
                          PhosphorIconsRegular.calendarPlus,
                          size: 24,
                          color: AppColors.ember,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            supportsBlocking
                                ? 'Belum ada jadwal fokus otomatis. Buat jadwal belajarmu agar blokir aplikasi aktif tepat waktu.'
                                : 'Belum ada jadwal fokus otomatis. Buat jadwal belajarmu agar pengingat dan sesi fokus aktif tepat waktu.',
                            style: AppTextTheme.body(color: inkMuted)
                                .copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.separated(
                  itemCount: schedules.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final schedule = schedules[index];
                    return _buildScheduleCard(
                      schedule: schedule,
                      reduceGlass: reduceGlass,
                      ink: ink,
                      inkMuted: inkMuted,
                    );
                  },
                ),
              ),

            // ── App Rules Section (Android System Blocking Only) ──────────────
            if (supportsBlocking) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                  child: Text(
                    'ATURAN APLIKASI',
                    style: AppTextTheme.overline(color: inkMuted),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      _buildAppRulesSummaryTile(
                        icon: PhosphorIconsRegular.prohibit,
                        color: AppColors.ember,
                        title: 'Aplikasi Diblokir',
                        subtitle: blockedRules.isEmpty
                            ? 'Ketuk untuk memilih aplikasi pengganggu'
                            : '${blockedRules.length} aplikasi ditahan saat fokus',
                        reduceGlass: reduceGlass,
                        ink: ink,
                        inkMuted: inkMuted,
                        onTap: () => AppRulesSheet.show(context, initialTab: 0),
                      ),
                      const SizedBox(height: 10),
                      _buildAppRulesSummaryTile(
                        icon: PhosphorIconsRegular.checkCircle,
                        color: AppColors.subjectSage,
                        title: 'Aplikasi Diizinkan (Pengecualian)',
                        subtitle: allowedRules.isEmpty
                            ? 'Aplikasi penting & belajar tetap bisa dibuka'
                            : '${allowedRules.length} aplikasi dikecualikan',
                        reduceGlass: reduceGlass,
                        ink: ink,
                        inkMuted: inkMuted,
                        onTap: () => AppRulesSheet.show(context, initialTab: 1),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Bottom breathing room
            const SliverToBoxAdapter(
              child: SizedBox(height: 32),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveSessionCard({
    required FocusSession session,
    required FocusControllerState controllerState,
    required int blockedCount,
    required int allowedCount,
    required bool reduceGlass,
    required bool isDark,
    required Color ink,
    required Color inkMuted,
  }) {
    final remaining = session.remainingAt(_now);
    final caps = controllerState.capabilities;
    final bool blockingUnavailable = caps.supportsSystemAppBlocking &&
        (!caps.hasAllAndroidBlockingPermissions ||
            !controllerState.isEnforcementActive);
    final String? blockingWarning = !caps.supportsSystemAppBlocking
        ? null
        : !caps.hasUsageAccessPermission
            ? 'Pemblokiran aplikasi belum aktif — aktifkan Akses Penggunaan.'
            : !caps.hasOverlayPermission
                ? 'Pemblokiran aplikasi belum aktif — aktifkan izin Overlay.'
                : controllerState.enforcementError == 'fgs_start_rejected'
                    ? 'Pemblokir latar belakang dibatasi sistem — ketuk Sinkronkan.'
                    : (controllerState.enforcementError ==
                                'overlay_window_failed' ||
                            controllerState.enforcementError ==
                                'shield_launch_blocked')
                        ? 'Overlay pemblokir tertahan sistem — aktifkan izin jendela latar belakang.'
                        : !controllerState.isEnforcementActive
                            ? 'Pemblokir aplikasi belum berjalan — periksa izin di bawah.'
                            : null;
    return GlassSurface(
      variant: GlassVariant.card,
      reduceGlass: reduceGlass,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.ember.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  session.wasAutomatic ? 'OTOMATIS AKTIF' : 'SESI AKTIF',
                  style: AppTextTheme.overline(color: AppColors.ember),
                ),
              ),
              const Spacer(),
              if (session.blockedAttemptsCount > 0)
                Text(
                  '${session.blockedAttemptsCount} dicegah',
                  style: AppTextTheme.meta(color: AppColors.ember),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.label,
                      style: AppTextTheme.title(color: ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      caps.supportsSystemAppBlocking
                          ? '$blockedCount diblokir · $allowedCount pengecualian'
                          : 'Mode Fokus Terpandu · Pengingat & layar fokus aktif',
                      style: AppTextTheme.meta(color: inkMuted),
                    ),
                  ],
                ),
              ),
              Text(
                _formatRemaining(remaining),
                style: AppTextTheme.displayL(color: ink).copyWith(
                  fontFamily: 'GeistMono',
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: session.progressAt(_now),
              minHeight: 5,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.08),
              color: AppColors.ember,
            ),
          ),
          if (blockingUnavailable && blockingWarning != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.ember.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.ember.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsRegular.warningCircle,
                    size: 16,
                    color: AppColors.ember,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      blockingWarning,
                      style: AppTextTheme.meta(color: AppColors.ember)
                          .copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => FocusShieldOverlay.show(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    side: BorderSide(color: inkMuted.withValues(alpha: 0.35)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Layar Fokus'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _confirmStopSession,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ember,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Akhiri Sesi'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStartCard({
    required List<FocusSchedule> schedules,
    required bool supportsBlocking,
    required bool reduceGlass,
    required bool isDark,
    required Color ink,
    required Color inkMuted,
  }) {
    final enabledSchedules = schedules.where((s) => s.isEnabled).toList();
    DateTime? nextStart;
    FocusSchedule? nextSchedule;
    for (final s in enabledSchedules) {
      final candidate = s.nextStartAfter(_now);
      if (candidate != null &&
          (nextStart == null || candidate.isBefore(nextStart))) {
        nextStart = candidate;
        nextSchedule = s;
      }
    }

    return GlassSurface(
      variant: GlassVariant.card,
      reduceGlass: reduceGlass,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                PhosphorIconsFill.shieldCheck,
                size: 20,
                color: AppColors.ember,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mulai Fokus Cepat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextTheme.taskTitle(color: ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            nextSchedule != null
                ? 'Jadwal berikutnya: ${nextSchedule.name} (${nextSchedule.formattedTimeRange})'
                : supportsBlocking
                    ? 'Aktifkan sesi fokus instan untuk menahan aplikasi pengganggu.'
                    : 'Aktifkan sesi fokus instan dengan pengatur waktu & layar fokus.',
            style: AppTextTheme.meta(color: inkMuted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final mins in const [25, 45, 60]) ...[
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: mins == 60 ? 0 : 8),
                    child: InkWell(
                      onTap: () => unawaited(_handleQuickFocusTap(mins)),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.ember.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          '$mins mnt',
                          style: AppTextTheme.label(color: ink)
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformStatusCard({
    required FocusControllerState state,
    required bool reduceGlass,
    required Color ink,
    required Color inkMuted,
  }) {
    final caps = state.capabilities;
    if (caps.supportsSystemAppBlocking) {
      final hasFgsError = state.enforcementError == 'fgs_start_rejected';
      final allStandardReady = caps.hasAllAndroidBlockingPermissions &&
          caps.hasExactAlarmPermission &&
          caps.hasNotificationPermission &&
          caps.isIgnoringBatteryOptimizations &&
          !hasFgsError;

      final List<Widget> diagnosticCards = [];

      if (allStandardReady) {
        diagnosticCards.add(
          GlassSurface(
            variant: GlassVariant.card,
            reduceGlass: reduceGlass,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 18,
                  color: AppColors.subjectSage,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pemblokir aplikasi & alarm jadwal Android siap bekerja otomatis.',
                    style: AppTextTheme.meta(color: inkMuted),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        diagnosticCards.add(
          GlassSurface(
            variant: GlassVariant.card,
            reduceGlass: reduceGlass,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.warningCircle,
                      size: 18,
                      color: AppColors.ember,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        caps.hasAllAndroidBlockingPermissions
                            ? 'Perhatian Jadwal & Layanan Fokus'
                            : 'Izin Blokir Aplikasi Diperlukan',
                        style: AppTextTheme.taskTitle(color: ink)
                            .copyWith(fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  caps.hasAllAndroidBlockingPermissions
                      ? 'Aktifkan pengaturan berikut agar jadwal & layanan fokus berjalan konsisten di latar belakang.'
                      : 'Aktifkan semua izin berikut agar Humint dapat menahan aplikasi pengganggu saat Mode Fokus berjalan.',
                  style: AppTextTheme.meta(color: inkMuted),
                ),
                const SizedBox(height: 12),
                if (!caps.hasUsageAccessPermission)
                  _PermissionRow(
                    label: 'Akses Penggunaan Aplikasi (Usage Access)',
                    ink: ink,
                    onTap: () => ref
                        .read(focusPlatformBridgeProvider)
                        .requestUsageAccessPermission(),
                  ),
                if (!caps.hasOverlayPermission) ...[
                  const SizedBox(height: 8),
                  _PermissionRow(
                    label: 'Tampil di Atas Aplikasi Lain (Overlay)',
                    ink: ink,
                    onTap: () => ref
                        .read(focusPlatformBridgeProvider)
                        .requestOverlayPermission(),
                  ),
                ],
                if (!caps.hasNotificationPermission) ...[
                  const SizedBox(height: 8),
                  _PermissionRow(
                    label: 'Notifikasi Layanan Fokus (wajib untuk pemblokir aktif)',
                    ink: ink,
                    onTap: () => ref
                        .read(focusPlatformBridgeProvider)
                        .openAppNotificationSettings(),
                  ),
                ],
                if (!caps.hasExactAlarmPermission) ...[
                  const SizedBox(height: 8),
                  _PermissionRow(
                    label: 'Alarm Tepat Waktu (agar jadwal tidak tertunda)',
                    ink: ink,
                    onTap: () => ref
                        .read(focusPlatformBridgeProvider)
                        .requestExactAlarmPermission(),
                  ),
                ],
                if (!caps.isIgnoringBatteryOptimizations) ...[
                  const SizedBox(height: 8),
                  _PermissionRow(
                    label: 'Baterai Tanpa Batas (hindari layanan mati otomatis)',
                    ink: ink,
                    onTap: () => ref
                        .read(focusPlatformBridgeProvider)
                        .requestIgnoreBatteryOptimizations(),
                  ),
                ],
                if (hasFgsError) ...[
                  const SizedBox(height: 8),
                  _PermissionRow(
                    label: 'Layanan latar belakang dibatasi sistem',
                    ink: ink,
                    actionLabel: 'Sinkronkan',
                    onTap: () => unawaited(
                      ref
                          .read(focusControllerProvider.notifier)
                          .syncEverything(loadApps: false),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }

      if (caps.isXiaomiHyperOs) {
        diagnosticCards.add(const SizedBox(height: 12));
        diagnosticCards.add(
          GlassSurface(
            variant: GlassVariant.card,
            reduceGlass: reduceGlass,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.shieldWarning,
                      size: 18,
                      color: AppColors.ember,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Optimasi Xiaomi / HyperOS',
                        style: AppTextTheme.taskTitle(color: ink)
                            .copyWith(fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Perangkat HyperOS/MIUI dapat menghentikan pemblokir jika izin khusus latar belakang belum aktif.',
                  style: AppTextTheme.meta(color: inkMuted),
                ),
                const SizedBox(height: 10),
                _PermissionRow(
                  label: 'Mulai Otomatis (Autostart)',
                  ink: ink,
                  actionLabel: 'Buka',
                  onTap: () => ref
                      .read(focusPlatformBridgeProvider)
                      .openOemAutostartSettings(),
                ),
                const SizedBox(height: 6),
                _PermissionRow(
                  label: 'Jendela Pop-up Latar Belakang',
                  ink: ink,
                  actionLabel: 'Buka',
                  onTap: () => ref
                      .read(focusPlatformBridgeProvider)
                      .openOemBackgroundSettings(),
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: diagnosticCards,
      );
    }

    return GlassSurface(
      key: const ValueKey('ios-guided-mode-card'),
      variant: GlassVariant.card,
      reduceGlass: reduceGlass,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              PhosphorIconsRegular.info,
              size: 18,
              color: AppColors.subjectSky,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode Fokus Terpandu (iOS)',
                  style: AppTextTheme.taskTitle(color: ink)
                      .copyWith(fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'iOS membatasi pemblokiran aplikasi pihak ketiga secara sistem (Screen Time). Jadwal fokus otomatis, notifikasi pengingat sesi, pengatur waktu, dan Layar Fokus tetap berjalan penuh di perangkat ini.',
                  style: AppTextTheme.meta(color: inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard({
    required FocusSchedule schedule,
    required bool reduceGlass,
    required Color ink,
    required Color inkMuted,
  }) {
    return InkWell(
      onTap: () => FocusScheduleSheet.show(context, scheduleToEdit: schedule),
      borderRadius: BorderRadius.circular(22),
      child: GlassSurface(
        variant: GlassVariant.card,
        reduceGlass: reduceGlass,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 40,
              decoration: BoxDecoration(
                color: schedule.color,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    schedule.name,
                    style: AppTextTheme.taskTitle(color: ink)
                        .copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${schedule.formattedTimeRange} · ${schedule.formattedDaysSummary}',
                    style: AppTextTheme.meta(color: inkMuted),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                PhosphorIconsRegular.trash,
                size: 18,
                color: inkMuted,
              ),
              tooltip: 'Hapus Jadwal',
              onPressed: () => _deleteSchedule(schedule),
            ),
            Switch.adaptive(
              value: schedule.isEnabled,
              activeTrackColor: AppColors.ember,
              onChanged: (val) =>
                  unawaited(_handleScheduleToggle(schedule.id, val)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupIncompleteBanner({
    required FocusControllerState state,
    required Color ink,
  }) {
    final total = state.totalSetupStepCount;
    final granted = state.grantedSetupStepCount;
    return InkWell(
      key: const ValueKey('focus-setup-incomplete-banner'),
      onTap: () => unawaited(_openPermissionSetupSheet()),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.ember.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.ember.withValues(alpha: 0.42),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              PhosphorIconsFill.warningCircle,
              size: 18,
              color: AppColors.ember,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Setup incomplete · Tap to enable permissions',
                style: AppTextTheme.label(color: ink).copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (total > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.ember.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$granted/$total',
                  style: AppTextTheme.meta(color: AppColors.ember).copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 6),
            const Icon(
              PhosphorIconsRegular.caretRight,
              size: 16,
              color: AppColors.ember,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppRulesSummaryTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool reduceGlass,
    required Color ink,
    required Color inkMuted,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: GlassSurface(
        variant: GlassVariant.card,
        reduceGlass: reduceGlass,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextTheme.taskTitle(color: ink)
                        .copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextTheme.meta(color: inkMuted)
                        .copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(PhosphorIconsRegular.caretRight, size: 18, color: inkMuted),
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.ink,
    required this.onTap,
    this.actionLabel = 'Izinkan',
  });

  final String label;
  final Color ink;
  final VoidCallback onTap;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextTheme.label(color: ink),
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            actionLabel,
            style: AppTextTheme.label(color: AppColors.ember)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
