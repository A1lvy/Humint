import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Intentional placeholder screen for the "Statistik" tab (scheduled for Milestone 3.8).
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24.0),
              Text(
                'Statistik Belajar',
                style: AppTextTheme.title(color: ink),
              ),
              const Expanded(
                child: EmptyStateWidget(
                  icon: PhosphorIconsRegular.chartBar,
                  title: 'Grafik dan ringkasan penyelesaian',
                  description:
                      'Statistik mingguan dan analisis mata pelajaran akan hadir di Milestone 3.8.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
