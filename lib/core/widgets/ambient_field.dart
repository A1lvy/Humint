import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';

/// Ambient field background: 3 large soft color blobs positioned behind the screen.
///
/// Colored subtly by the subject of the most urgent task.
/// Moves with a very slow, calming motion.
/// Automatically disabled when animations are disabled or in reduced-glass mode.
class AmbientField extends StatefulWidget {
  const AmbientField({
    super.key,
    this.primaryColor,
    this.reduceGlass = false,
    this.child,
  });

  final Color? primaryColor;
  final bool reduceGlass;
  final Widget? child;

  @override
  State<AmbientField> createState() => _AmbientFieldState();
}

class _AmbientFieldState extends State<AmbientField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );

    if (!widget.reduceGlass) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AmbientField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceGlass != oldWidget.reduceGlass) {
      if (widget.reduceGlass) {
        _controller.stop();
      } else {
        _controller.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final systemDisable =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool shouldReduce = widget.reduceGlass || systemDisable;

    final Color subjectColor = widget.primaryColor ?? AppColors.subjectSage;
    final Color secondaryColor = isDark
        ? AppColors.ember.withValues(alpha: 0.12)
        : AppColors.ember.withValues(alpha: 0.08);

    final Color baseBlobColor = isDark
        ? subjectColor.withValues(alpha: 0.16)
        : subjectColor.withValues(alpha: 0.12);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Solid background
        Container(
          color: isDark ? AppColors.bgDark : AppColors.bgLight,
        ),

        // Ambient blobs (rendered via fast radial gradients for 60fps)
        if (!shouldReduce)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final double t = _controller.value;
              final double shift1 = math.sin(t * math.pi * 2) * 40.0;
              final double shift2 = math.cos(t * math.pi * 2) * 50.0;

              return CustomPaint(
                painter: _AmbientBlobsPainter(
                  blob1Center: Offset(0.2, 0.15 + (shift1 / 600)),
                  blob2Center: Offset(0.85, 0.45 + (shift2 / 600)),
                  blob3Center: Offset(0.35, 0.85 - (shift1 / 600)),
                  color1: baseBlobColor,
                  color2: secondaryColor,
                  color3:
                      baseBlobColor.withValues(alpha: baseBlobColor.a * 0.7),
                ),
              );
            },
          ),

        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _AmbientBlobsPainter extends CustomPainter {
  const _AmbientBlobsPainter({
    required this.blob1Center,
    required this.blob2Center,
    required this.blob3Center,
    required this.color1,
    required this.color2,
    required this.color3,
  });

  final Offset blob1Center;
  final Offset blob2Center;
  final Offset blob3Center;
  final Color color1;
  final Color color2;
  final Color color3;

  @override
  void paint(Canvas canvas, Size size) {
    _drawBlob(
      canvas,
      Offset(size.width * blob1Center.dx, size.height * blob1Center.dy),
      size.width * 0.55,
      color1,
    );

    _drawBlob(
      canvas,
      Offset(size.width * blob2Center.dx, size.height * blob2Center.dy),
      size.width * 0.5,
      color2,
    );

    _drawBlob(
      canvas,
      Offset(size.width * blob3Center.dx, size.height * blob3Center.dy),
      size.width * 0.6,
      color3,
    );
  }

  void _drawBlob(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color,
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientBlobsPainter oldDelegate) {
    return oldDelegate.blob1Center != blob1Center ||
        oldDelegate.blob2Center != blob2Center ||
        oldDelegate.color1 != color1 ||
        oldDelegate.color2 != color2;
  }
}
