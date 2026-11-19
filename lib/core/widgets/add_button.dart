import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Floating circular ember add button.
///
/// Features:
/// - Single accent ember (#FF6B35)
/// - 56dp diameter circle with ember glow shadow
/// - Hero container transform target for the add/edit bottom sheet
/// - [HapticFeedback.mediumImpact] on tap
/// - 48dp+ accessible touch target
class AddButton extends StatelessWidget {
  const AddButton({
    super.key,
    required this.onTap,
    this.heroTag = 'add-task-button',
  });

  final VoidCallback onTap;
  final Object heroTag;

  static const double size = 56.0;

  void _handleTap() {
    HapticFeedback.mediumImpact();
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tambah tugas baru',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Hero(
          tag: heroTag,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.ember,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.ember.withValues(alpha: 0.38),
                  blurRadius: 20.0,
                  spreadRadius: 2.0,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1.0,
              ),
            ),
            child: const Center(
              child: Icon(
                PhosphorIconsRegular.plus,
                color: Colors.white,
                size: 26.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
