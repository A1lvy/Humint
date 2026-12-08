import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/ambient_field.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/domain/focus_session.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Full-screen distraction-free Focus Shield view displaying live session
/// countdown, protected apps summary, and early-exit confirmation.
class FocusShieldOverlay extends ConsumerStatefulWidget {
  const FocusShieldOverlay({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const FocusShieldOverlay(),
      ),
    );
  }

  @override
  ConsumerState<FocusShieldOverlay> createState() =>
      _FocusShieldOverlayState();
}

class _FocusShieldOverlayState extends ConsumerState<FocusShieldOverlay> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatCountdown(Duration d) {
    final totalSec = d.inSeconds.clamp(0, 86400);
    final h = totalSec ~/ 3600;
    final m = (totalSec % 3600) ~/ 60;
    final s = totalSec % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:'
          '${m.toString().padLeft(2, '0')}:'
          '${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _confirmEndSession() async {
    final supportsBlocking =
        ref.read(focusControllerProvider).capabilities.supportsSystemAppBlocking;
    final shouldEnd = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Akhiri Sesi Fokus?'),
        content: Text(
          supportsBlocking
              ? 'Blokir aplikasi akan dinonaktifkan lebih awal sebelum waktu target selesai.'
              : 'Sesi fokus akan dihentikan lebih awal sebelum waktu target selesai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Lanjut Fokus'),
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

    if (shouldEnd == true && mounted) {
      await ref
          .read(focusControllerProvider.notifier)
          .stopActiveSession(completed: false);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeAsync = ref.watch(activeFocusSessionProvider);
    final rulesAsync = ref.watch(focusAppRulesProvider);
    final reduceGlass = ref.watch(settingsProvider).reduceGlass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    final supportsBlocking =
        ref.watch(focusControllerProvider).capabilities.supportsSystemAppBlocking;
    final FocusSession? session = activeAsync.valueOrNull;
    final rules = rulesAsync.valueOrNull ?? const [];
    final blockedCount = rules.where((r) => r.isBlocked).length;
    final allowedCount = rules.where((r) => r.isAllowedException).length;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientField()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            PhosphorIconsFill.shieldCheck,
                            color: AppColors.ember,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'PERISAI FOKUS',
                            style: AppTextTheme.overline(color: AppColors.ember),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          PhosphorIconsRegular.x,
                          color: inkMuted,
                          size: 22,
                        ),
                        tooltip: 'Tutup layar fokus',
                      ),
                    ],
                  ),
                  const Spacer(),
                  GlassSurface(
                    variant: GlassVariant.sheet,
                    reduceGlass: reduceGlass,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          session?.label ?? 'Sesi Fokus Selesai',
                          textAlign: TextAlign.center,
                          style: AppTextTheme.title(color: ink),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          session != null
                              ? 'Tetap di jalur belajarmu tanpa distraksi.'
                              : supportsBlocking
                                  ? 'Semua aplikasi sudah dibuka kembali.'
                                  : 'Sesi fokus telah selesai.',
                          textAlign: TextAlign.center,
                          style: AppTextTheme.body(color: inkMuted),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          session != null
                              ? _formatCountdown(session.remainingAt(_now))
                              : '00:00',
                          style: AppTextTheme.displayL(color: ink).copyWith(
                            fontFamily: 'GeistMono',
                            fontSize: 48,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (session != null) ...[
                          const SizedBox(height: 18),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: session.progressAt(_now),
                              minHeight: 6,
                              backgroundColor: isDark
                                  ? Colors.white.withValues(alpha: 0.12)
                                  : Colors.black.withValues(alpha: 0.08),
                              color: AppColors.ember,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: supportsBlocking
                              ? [
                                  _StatBadge(
                                    label: '$blockedCount Diblokir',
                                    color: AppColors.ember,
                                    ink: ink,
                                  ),
                                  const SizedBox(width: 12),
                                  _StatBadge(
                                    label: '$allowedCount Pengecualian',
                                    color: AppColors.subjectSage,
                                    ink: ink,
                                  ),
                                ]
                              : [
                                  _StatBadge(
                                    label: 'Mode Fokus Terpandu',
                                    color: AppColors.subjectSky,
                                    ink: ink,
                                  ),
                                ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (session != null) ...[
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ember,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Kembali ke Daftar Tugas',
                        style: AppTextTheme.label(color: Colors.white)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _confirmEndSession,
                      child: Text(
                        'Akhiri Sesi Lebih Awal',
                        style: AppTextTheme.label(color: inkMuted),
                      ),
                    ),
                  ] else
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ember,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Tutup',
                        style: AppTextTheme.label(color: Colors.white)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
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

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.label,
    required this.color,
    required this.ink,
  });

  final String label;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTextTheme.meta(color: ink),
      ),
    );
  }
}
