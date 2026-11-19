import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:humint/core/theme/app_colors.dart';

/// Glass "bead" checkbox — the signature completion control of Humint.
///
/// On tap:
/// - Triggers [HapticFeedback.lightImpact]
/// - Liquid rises inside the circular bead via a wave [CustomPainter] (~400ms)
/// - Check mark draws across as liquid settles
/// - 48dp minimum touch target for accessibility
class GlassBead extends StatefulWidget {
  const GlassBead({
    super.key,
    required this.isDone,
    required this.onToggle,
    this.accentColor,
    this.size = 26.0,
    this.semanticLabel,
  });

  final bool isDone;
  final VoidCallback onToggle;
  final Color? accentColor;
  final double size;
  final String? semanticLabel;

  @override
  State<GlassBead> createState() => _GlassBeadState();
}

class _GlassBeadState extends State<GlassBead>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: widget.isDone ? 1.0 : 0.0,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant GlassBead oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDone != widget.isDone) {
      if (widget.isDone) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color fillColor = widget.accentColor ?? AppColors.ember;

    final String label = widget.semanticLabel ??
        (widget.isDone ? 'Tandai belum selesai' : 'Tandai selesai');

    return Semantics(
      label: label,
      checked: widget.isDone,
      enabled: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: SizedBox(
          width: 48.0,
          height: 48.0,
          child: Center(
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                return CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _BeadPainter(
                    progress: _animation.value,
                    fillColor: fillColor,
                    isDark: isDark,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  const _BeadPainter({
    required this.progress,
    required this.fillColor,
    required this.isDark,
  });

  final double progress;
  final Color fillColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final circleRect = Rect.fromCircle(center: center, radius: radius);

    // 1. Base glass bead fill
    final baseFillPaint = Paint()
      ..color = isDark ? const Color(0x1AFFFFFF) : const Color(0x52FFFFFF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, baseFillPaint);

    // 2. Liquid wave fill inside the bead
    if (progress > 0.0) {
      canvas.save();
      canvas.clipPath(Path()..addOval(circleRect));

      final wavePaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill;

      final wavePath = Path();
      final waterHeight = size.height * (1.0 - progress);
      const waveAmplitude = 1.8;
      final waveFrequency = (math.pi * 2) / size.width;
      final phase = progress * math.pi * 3;

      wavePath.moveTo(0, size.height);
      wavePath.lineTo(0, waterHeight);

      for (double x = 0; x <= size.width; x += 1.0) {
        final y = waterHeight +
            math.sin(x * waveFrequency + phase) *
                waveAmplitude *
                (1.0 - (progress - 0.5).abs() * 1.5).clamp(0.0, 1.0);
        wavePath.lineTo(x, y);
      }

      wavePath.lineTo(size.width, size.height);
      wavePath.close();

      canvas.drawPath(wavePath, wavePaint);
      canvas.restore();
    }

    // 3. Specular rim highlight
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          isDark ? const Color(0x80FFFFFF) : const Color(0xCCFFFFFF),
          isDark ? const Color(0x1AFFFFFF) : const Color(0x33FFFFFF),
        ],
      ).createShader(circleRect);
    canvas.drawCircle(center, radius - 0.6, rimPaint);

    // 4. White check mark draws as progress completes
    if (progress > 0.35) {
      final checkProgress = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);
      final checkPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final p1 = Offset(size.width * 0.28, size.height * 0.52);
      final p2 = Offset(size.width * 0.44, size.height * 0.68);
      final p3 = Offset(size.width * 0.72, size.height * 0.34);

      final checkPath = Path();
      if (checkProgress <= 0.5) {
        final t = checkProgress / 0.5;
        checkPath.moveTo(p1.dx, p1.dy);
        checkPath.lineTo(
          p1.dx + (p2.dx - p1.dx) * t,
          p1.dy + (p2.dy - p1.dy) * t,
        );
      } else {
        final t = (checkProgress - 0.5) / 0.5;
        checkPath.moveTo(p1.dx, p1.dy);
        checkPath.lineTo(p2.dx, p2.dy);
        checkPath.lineTo(
          p2.dx + (p3.dx - p2.dx) * t,
          p2.dy + (p3.dy - p2.dy) * t,
        );
      }
      canvas.drawPath(checkPath, checkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BeadPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.isDark != isDark;
  }
}
