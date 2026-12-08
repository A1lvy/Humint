import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Organic luminous voice orb driven by live microphone amplitude.
///
/// Styled strictly in Humint's Ember + warm apricot + slate glass palette
/// and isolated inside a [RepaintBoundary] for 60fps performance on mid-range
/// Android GPUs.
class VoiceOrbVisualizer extends StatefulWidget {
  const VoiceOrbVisualizer({
    super.key,
    required this.amplitude,
    this.isMuted = false,
    this.isProcessing = false,
    this.disableAnimations = false,
  });

  final double amplitude;
  final bool isMuted;
  final bool isProcessing;
  final bool disableAnimations;

  @override
  State<VoiceOrbVisualizer> createState() => _VoiceOrbVisualizerState();
}

class _VoiceOrbVisualizerState extends State<VoiceOrbVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _phaseController;
  double _smoothedAmplitude = 0.0;

  @override
  void initState() {
    super.initState();
    _phaseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..addListener(_stepAmplitude);

    _syncMotion();
  }

  void _stepAmplitude() {
    final target = widget.isMuted
        ? 0.0
        : widget.isProcessing
            ? 0.28
            : widget.amplitude.clamp(0.0, 1.0);
    // Smooth exponential attack / decay so voice spikes feel organic.
    final lerpFactor = target > _smoothedAmplitude ? 0.34 : 0.14;
    _smoothedAmplitude += (target - _smoothedAmplitude) * lerpFactor;
  }

  void _syncMotion() {
    if (widget.disableAnimations || widget.isMuted) {
      if (_phaseController.isAnimating) {
        _phaseController.stop();
      }
      _smoothedAmplitude = widget.isMuted ? 0.0 : widget.amplitude.clamp(0.0, 1.0);
    } else if (!_phaseController.isAnimating) {
      _phaseController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant VoiceOrbVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isMuted != widget.isMuted ||
        oldWidget.disableAnimations != widget.disableAnimations) {
      _syncMotion();
    }
    if (widget.disableAnimations || widget.isMuted) {
      _smoothedAmplitude = widget.isMuted ? 0.0 : widget.amplitude.clamp(0.0, 1.0);
    }
  }

  @override
  void dispose() {
    _phaseController.removeListener(_stepAmplitude);
    _phaseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isMuted = widget.isMuted;
    final bool isProcessing = widget.isProcessing;

    return RepaintBoundary(
      child: SizedBox(
        width: 220.0,
        height: 220.0,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _phaseController,
              builder: (context, _) {
                return CustomPaint(
                  size: const Size(220.0, 220.0),
                  painter: _VoiceOrbPainter(
                    phase: _phaseController.value,
                    amplitude: _smoothedAmplitude,
                    isMuted: isMuted,
                    isProcessing: isProcessing,
                  ),
                );
              },
            ),
            AnimatedSwitcher(
              duration: widget.disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              child: Icon(
                isMuted
                    ? PhosphorIconsFill.microphoneSlash
                    : PhosphorIconsFill.microphone,
                key: ValueKey('${isMuted}_$isProcessing'),
                size: 32.0,
                color: isMuted
                    ? const Color(0xCCEEF2F6)
                    : Colors.white.withValues(alpha: 0.96),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceOrbPainter extends CustomPainter {
  const _VoiceOrbPainter({
    required this.phase,
    required this.amplitude,
    required this.isMuted,
    required this.isProcessing,
  });

  final double phase;
  final double amplitude;
  final bool isMuted;
  final bool isProcessing;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    const double tau = math.pi * 2.0;
    final double breath = math.sin(phase * tau);
    final double activeLevel = isMuted ? 0.0 : amplitude.clamp(0.0, 1.0);

    // 1. Subtle outer atmospheric halo (single pass, muted slate when paused)
    final Color haloPrimary = isMuted
        ? AppColors.subjectSlate.withValues(alpha: 0.16)
        : AppColors.ember.withValues(alpha: 0.18 + activeLevel * 0.22);
    final double haloRadius = 74.0 + (isMuted ? 0.0 : activeLevel * 28.0 + breath * 3.0);

    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          haloPrimary,
          haloPrimary.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: haloRadius + 18.0));
    canvas.drawCircle(center, haloRadius + 18.0, haloPaint);

    // 2. Amplitude-reactive harmonic rings (hidden when muted)
    if (!isMuted) {
      final double ring1Radius =
          58.0 + activeLevel * 22.0 + math.sin(phase * tau) * 3.5;
      final double ring2Radius =
          70.0 + activeLevel * 32.0 + math.cos(phase * tau + 0.8) * 4.0;

      final ring1Paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AppColors.subjectApricot
            .withValues(alpha: (0.28 + activeLevel * 0.36).clamp(0.0, 0.72));
      canvas.drawCircle(center, ring1Radius, ring1Paint);

      final ring2Paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = AppColors.ember
            .withValues(alpha: (0.14 + activeLevel * 0.26).clamp(0.0, 0.5));
      canvas.drawCircle(center, ring2Radius, ring2Paint);
    }

    // 3. Core organic orb body
    final double coreScale = isMuted
        ? 0.92
        : 1.0 + activeLevel * 0.16 + (isProcessing ? breath * 0.05 : breath * 0.025);
    final double coreRadius = 48.0 * coreScale;

    final List<Color> coreColors = isMuted
        ? const [
            Color(0xCC5A6775),
            Color(0xE62E3742),
          ]
        : isProcessing
            ? const [
                AppColors.subjectApricot,
                AppColors.ember,
                Color(0xFFC8461C),
              ]
            : const [
                Color(0xFFFFB48A),
                AppColors.ember,
                Color(0xFFD64B1C),
              ];

    final corePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.28, -0.32),
        radius: 0.95,
        colors: coreColors,
      ).createShader(Rect.fromCircle(center: center, radius: coreRadius));
    canvas.drawCircle(center, coreRadius, corePaint);

    // 4. Crisp glass specular rim
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isMuted ? 0.26 : 0.62),
          Colors.white.withValues(alpha: 0.06),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: coreRadius));
    canvas.drawCircle(center, coreRadius - 0.7, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _VoiceOrbPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.isMuted != isMuted ||
        oldDelegate.isProcessing != isProcessing;
  }
}
