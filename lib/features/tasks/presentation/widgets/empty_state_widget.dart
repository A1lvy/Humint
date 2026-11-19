import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';

/// Calming, editorial empty state widget featuring Instrument Serif Italic.
///
/// Used across task lists, subject views, search, and filtered states.
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    required this.title,
    this.description,
    this.action,
    this.icon,
  });

  /// Editorial headline set in [AppTextTheme.accentLine] (Instrument Serif Italic).
  final String title;

  /// Optional explanatory body text.
  final String? description;

  /// Optional action widget (e.g. CTA button).
  final Widget? action;

  /// Optional decorative icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 48.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Container(
                width: 64.0,
                height: 64.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? const Color(0x14FFFFFF)
                      : const Color(0x40FFFFFF),
                  border: Border.all(
                    color: isDark
                        ? const Color(0x24FFFFFF)
                        : const Color(0x1F000000),
                    width: 1.0,
                  ),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 28.0,
                    color: inkMuted,
                  ),
                ),
              ),
              const SizedBox(height: 20.0),
            ],
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextTheme.accentLine(color: ink),
            ),
            if (description != null) ...[
              const SizedBox(height: 8.0),
              Text(
                description!,
                textAlign: TextAlign.center,
                style: AppTextTheme.body(color: inkMuted),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24.0),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
