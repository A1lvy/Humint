import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/core/widgets/skeleton_shimmer.dart';
import 'package:humint/features/stats/data/stats_providers.dart';
import 'package:humint/features/stats/domain/productivity_stats.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Full productivity and learning analytics dashboard for Humint.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(productivityStatsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: statsAsync.when(
          loading: () => _buildLoading(ink, inkMuted),
          error: (err, _) => _buildError(err, ink, inkMuted),
          data: (stats) => _buildContent(context, stats, isDark, ink, inkMuted),
        ),
      ),
    );
  }

  Widget _buildLoading(Color ink, Color inkMuted) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24.0),
          Text(
            'Statistik Belajar',
            style: AppTextTheme.title(color: ink),
          ),
          const SizedBox(height: 4.0),
          Text(
            'Ringkasan produktivitas & progres akademik',
            style: AppTextTheme.body(color: inkMuted),
          ),
          const SizedBox(height: 24.0),
          const SkeletonShimmer(height: 100, borderRadius: 22),
          const SizedBox(height: 16.0),
          const Row(
            children: [
              Expanded(child: SkeletonShimmer(height: 90, borderRadius: 20)),
              SizedBox(width: 12),
              Expanded(child: SkeletonShimmer(height: 90, borderRadius: 20)),
              SizedBox(width: 12),
              Expanded(child: SkeletonShimmer(height: 90, borderRadius: 20)),
            ],
          ),
          const SizedBox(height: 24.0),
          const SkeletonShimmer(height: 200, borderRadius: 22),
        ],
      ),
    );
  }

  Widget _buildError(Object err, Color ink, Color inkMuted) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              PhosphorIconsRegular.warningCircle,
              size: 48,
              color: AppColors.ember,
            ),
            const SizedBox(height: 16),
            Text(
              'Gagal memuat statistik',
              style: AppTextTheme.title(color: ink),
            ),
            const SizedBox(height: 8),
            Text(
              err.toString(),
              style: AppTextTheme.body(color: inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProductivityStats stats,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    if (stats.totalTasks == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24.0),
            Text(
              'Statistik Belajar',
              style: AppTextTheme.title(color: ink),
            ),
            const SizedBox(height: 4.0),
            Text(
              'Ringkasan produktivitas & progres akademik',
              style: AppTextTheme.body(color: inkMuted),
            ),
            const Expanded(
              child: EmptyStateWidget(
                icon: PhosphorIconsRegular.chartBar,
                title: 'Belum Ada Data Statistik',
                description:
                    'Tambahkan dan selesaikan beberapa tugas untuk melihat tren produktivitas dan analisis kebiasaan belajarmu.',
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24.0),
          // ── Header ───────────────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Statistik Belajar',
                      style: AppTextTheme.title(color: ink),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      'Ringkasan produktivitas & progres akademik',
                      style: AppTextTheme.body(color: inkMuted),
                      overflow: TextOverflow.ellipsis,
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
          const SizedBox(height: 20.0),

          // ── Insight Card ─────────────────────────────────────────────────────
          _buildInsightCard(stats.insightMessage, isDark, ink, inkMuted),
          const SizedBox(height: 16.0),

          // ── Key Metrics (3 Stat Cards) ───────────────────────────────────────
          _buildMetricCards(stats, isDark, ink, inkMuted),
          const SizedBox(height: 24.0),

          // ── Weekly Activity Chart ────────────────────────────────────────────
          _buildWeeklyChart(stats, isDark, ink, inkMuted),
          const SizedBox(height: 24.0),

          // ── Subject Progress Breakdown ───────────────────────────────────────
          if (stats.subjectProgressList.isNotEmpty) ...[
            _buildSubjectBreakdown(
              stats.subjectProgressList,
              isDark,
              ink,
              inkMuted,
            ),
            const SizedBox(height: 24.0),
          ],

          // Headroom for bottom floating navigation bar
          const SizedBox(height: 100.0),
        ],
      ),
    );
  }

  Widget _buildInsightCard(
    String message,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: AppColors.ember.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              PhosphorIconsFill.sparkle,
              size: 20,
              color: AppColors.ember,
            ),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Text(
              message,
              style: AppTextTheme.body(color: ink).copyWith(
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCards(
    ProductivityStats stats,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    final onTimePercent = (stats.onTimeRate * 100).round();
    final completionPercent = (stats.completionRate * 100).round();

    return Row(
      children: [
        // Streak Card
        Expanded(
          child: _MetricCard(
            icon: PhosphorIconsFill.fire,
            iconColor:
                stats.currentStreak > 0 ? AppColors.ember : inkMuted,
            value: '${stats.currentStreak}',
            unit: 'hari',
            label: 'Streak',
            caption: stats.currentStreak > 0 ? 'On-time aktif' : 'Belum aktif',
            ink: ink,
            inkMuted: inkMuted,
          ),
        ),
        const SizedBox(width: 10.0),

        // On-Time Card
        Expanded(
          child: _MetricCard(
            icon: PhosphorIconsRegular.timer,
            iconColor: AppColors.ember,
            value: '$onTimePercent',
            unit: '%',
            label: 'Tepat Waktu',
            caption: '${stats.onTimeTasks}/${stats.deadlineTasks} deadline',
            ink: ink,
            inkMuted: inkMuted,
          ),
        ),
        const SizedBox(width: 10.0),

        // Completion Rate Card
        Expanded(
          child: _MetricCard(
            icon: PhosphorIconsRegular.checkCircle,
            iconColor: AppColors.subjectSage,
            value: '$completionPercent',
            unit: '%',
            label: 'Tuntas',
            caption: '${stats.completedTasks}/${stats.totalTasks} tugas',
            ink: ink,
            inkMuted: inkMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart(
    ProductivityStats stats,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    final todayWeekday = DateTime.now().weekday;
    final weeklyCompletions = stats.weeklyCompletions;

    int maxCount = 0;
    for (final count in weeklyCompletions.values) {
      if (count > maxCount) maxCount = count;
    }
    final double maxY = math.max(5.0, (maxCount + 1).toDouble());

    const dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    final barGroups = <BarChartGroupData>[];
    for (int weekday = 1; weekday <= 7; weekday++) {
      final count = weeklyCompletions[weekday] ?? 0;
      final isToday = weekday == todayWeekday;

      barGroups.add(
        BarChartGroupData(
          x: weekday,
          barRods: [
            BarChartRodData(
              toY: count.toDouble(),
              color: isToday
                  ? AppColors.ember
                  : (isDark
                      ? const Color(0x99FFFFFF)
                      : const Color(0x805B6670)),
              width: 16.0,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(5.0),
              ),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: maxY,
                color: isDark
                    ? const Color(0x0FFFFFFF)
                    : const Color(0x08000000),
              ),
            ),
          ],
        ),
      );
    }

    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Aktivitas Minggu Ini',
                  style: AppTextTheme.taskTitle(color: ink),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                'Tugas selesai per hari',
                style: AppTextTheme.meta(color: inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 20.0),
          SizedBox(
            height: 150.0,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => isDark
                        ? const Color(0xE6101418)
                        : const Color(0xF0FFFFFF),
                    tooltipRoundedRadius: 8.0,
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 6.0,
                    ),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final day = dayLabels[group.x.toInt() - 1];
                      final val = rod.toY.toInt();
                      return BarTooltipItem(
                        '$day: $val tugas',
                        AppTextTheme.meta(
                          color: isDark ? AppColors.inkDark : AppColors.inkLight,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28.0,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt() - 1;
                        if (idx < 0 || idx >= 7) return const SizedBox.shrink();
                        final isDayToday = (idx + 1) == todayWeekday;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            dayLabels[idx],
                            style: AppTextTheme.meta(
                              color: isDayToday ? AppColors.ember : inkMuted,
                            ).copyWith(
                              fontWeight: isDayToday
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectBreakdown(
    List<SubjectProgress> subjects,
    bool isDark,
    Color ink,
    Color inkMuted,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Progres Mata Pelajaran',
                style: AppTextTheme.taskTitle(color: ink),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8.0),
            Text(
              '${subjects.length} mapel',
              style: AppTextTheme.meta(color: inkMuted),
            ),
          ],
        ),
        const SizedBox(height: 12.0),
        for (final subject in subjects)
          _SubjectProgressRow(
            subject: subject,
            isDark: isDark,
            ink: ink,
            inkMuted: inkMuted,
          ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.unit,
    required this.label,
    required this.caption,
    required this.ink,
    required this.inkMuted,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String unit;
  final String label;
  final String caption;
  final Color ink;
  final Color inkMuted;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(height: 10.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTextTheme.displayL(color: ink).copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 2.0),
                Text(
                  unit,
                  style: AppTextTheme.label(color: inkMuted).copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6.0),
          Text(
            label,
            style: AppTextTheme.label(color: ink).copyWith(
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2.0),
          Text(
            caption,
            style: AppTextTheme.meta(color: inkMuted).copyWith(
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SubjectProgressRow extends StatelessWidget {
  const _SubjectProgressRow({
    required this.subject,
    required this.isDark,
    required this.ink,
    required this.inkMuted,
  });

  final SubjectProgress subject;
  final bool isDark;
  final Color ink;
  final Color inkMuted;

  @override
  Widget build(BuildContext context) {
    final percent = (subject.completionRate * 100).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: GlassSurface(
        variant: GlassVariant.card,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          children: [
            Row(
              children: [
                // Subject color dot
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: subject.subjectColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: Text(
                    subject.subjectName,
                    style: AppTextTheme.body(color: ink).copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${subject.completedTasks}/${subject.totalTasks}',
                  style: AppTextTheme.meta(color: inkMuted),
                ),
                const SizedBox(width: 8.0),
                SizedBox(
                  width: 38.0,
                  child: Text(
                    '$percent%',
                    style: AppTextTheme.meta(
                      color: percent == 100 ? AppColors.subjectSage : ink,
                    ).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4.0),
              child: LinearProgressIndicator(
                value: subject.completionRate,
                minHeight: 5.0,
                backgroundColor: isDark
                    ? const Color(0x14FFFFFF)
                    : const Color(0x0F000000),
                valueColor: AlwaysStoppedAnimation<Color>(subject.subjectColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
