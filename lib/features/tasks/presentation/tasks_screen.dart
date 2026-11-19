import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Screen for "Hari ini" tasks tab (scheduled for full implementation in Milestone 3.3).
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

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
                'Hari Ini',
                style: AppTextTheme.title(color: ink),
              ),
              const Expanded(
                child: EmptyStateWidget(
                  icon: PhosphorIconsRegular.calendarCheck,
                  title: 'Hari ini bersih — waktu istirahat sejenak.',
                  description:
                      'Daftar tugas hari ini dan filter mapel lengkap akan hadir di Milestone 3.3.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
