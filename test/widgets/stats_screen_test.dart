import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/features/stats/data/stats_providers.dart';
import 'package:humint/features/stats/domain/productivity_stats.dart';
import 'package:humint/features/stats/presentation/stats_screen.dart';

void main() {
  Widget createTestWidget({required ProductivityStats stats}) {
    return ProviderScope(
      overrides: [
        productivityStatsProvider.overrideWithValue(AsyncValue.data(stats)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const StatsScreen(),
      ),
    );
  }

  testWidgets('displays empty state when totalTasks is 0', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      createTestWidget(stats: ProductivityStats.empty),
    );
    await tester.pump();

    expect(find.text('Statistik Belajar'), findsOneWidget);
    expect(find.text('Belum Ada Data Statistik'), findsOneWidget);
    expect(
      find.text(
        'Tambahkan dan selesaikan beberapa tugas untuk melihat tren produktivitas dan analisis kebiasaan belajarmu.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'displays metrics, weekly chart, and subject breakdown when data exists',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    const stats = ProductivityStats(
      totalTasks: 10,
      completedTasks: 8,
      completionRate: 0.8,
      deadlineTasks: 5,
      onTimeTasks: 4,
      onTimeRate: 0.8,
      currentStreak: 3,
      weeklyCompletions: {1: 2, 2: 1, 3: 3, 4: 0, 5: 2, 6: 0, 7: 0},
      subjectProgressList: [
        SubjectProgress(
          subjectId: 'sub-1',
          subjectName: 'Pemrograman Web',
          subjectColor: AppColors.subjectSky,
          totalTasks: 6,
          completedTasks: 5,
        ),
      ],
      insightMessage: 'Luar biasa! Streak 3 hari berturut-turut.',
    );

    await tester.pumpWidget(createTestWidget(stats: stats));
    await tester.pump();

    // Verify Title & Insight
    expect(find.text('Statistik Belajar'), findsOneWidget);
    expect(
        find.text('Luar biasa! Streak 3 hari berturut-turut.'), findsOneWidget);

    // Verify Metric Cards
    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Tepat Waktu'), findsOneWidget);
    expect(find.text('80'), findsWidgets); // 80% on time & 80% completion
    expect(find.text('Tuntas'), findsOneWidget);

    // Verify Weekly Chart
    expect(find.text('Aktivitas Minggu Ini'), findsOneWidget);

    // Verify Subject Breakdown
    expect(find.text('Progres Mata Pelajaran'), findsOneWidget);
    expect(find.text('Pemrograman Web'), findsOneWidget);
    expect(find.text('5/6'), findsOneWidget);
  });
}
