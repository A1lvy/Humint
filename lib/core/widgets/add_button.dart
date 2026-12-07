import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:humint/core/motion/spring_curves.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Backward-compatible alias for the redesigned floating Action Hub button.
typedef ActionHubButton = AddButton;

/// Floating squircle Ember button that opens Humint's global Action Hub.
///
/// Features:
/// - Refined rounded-square (squircle) geometry (`56dp x 56dp`, radius `18dp`)
/// - Single accent ember (`#FF6B35`) with subtle specular border and shadow
/// - Crisp `squaresFour` Action Hub symbol with tactile press scale
/// - [HapticFeedback.mediumImpact] on tap
/// - 48dp+ accessible touch target
class AddButton extends StatefulWidget {
  const AddButton({
    super.key,
    required this.onTap,
    this.heroTag = 'action-hub-button',
  });

  final VoidCallback onTap;
  final Object? heroTag;

  static const double size = 56.0;
  static const double borderRadius = 18.0;

  @override
  State<AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<AddButton> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (_isPressed == pressed) return;
    setState(() => _isPressed = pressed);
  }

  void _handleTap() {
    _setPressed(false);
    HapticFeedback.mediumImpact();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Semantics(
      label: 'Quick Actions',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _handleTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.94 : 1.0,
          duration: disableAnimations
              ? Duration.zero
              : _isPressed
                  ? const Duration(milliseconds: 110)
                  : const Duration(milliseconds: 220),
          curve: _isPressed ? Curves.easeOut : SpringCurves.snappyCurve,
          child: Container(
            width: AddButton.size,
            height: AddButton.size,
            decoration: BoxDecoration(
              color: AppColors.ember,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(AddButton.borderRadius),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ember.withValues(alpha: 0.34),
                  blurRadius: 20.0,
                  spreadRadius: 1.0,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1.0,
              ),
            ),
            child: const Center(
              child: Icon(
                PhosphorIconsFill.squaresFour,
                key: ValueKey('action-hub-grid'),
                color: Colors.white,
                size: 24.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
