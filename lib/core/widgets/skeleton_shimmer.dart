import 'package:flutter/material.dart';

/// Glass-tinted skeleton shimmer for loading states.
/// Never uses spinners on lists as per UX specification.
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({
    super.key,
    this.child,
    this.height = 72.0,
    this.borderRadius = 22.0,
  });

  final Widget? child;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-2.0 + 4.0 * _controller.value, 0),
              end: Alignment(-0.5 + 4.0 * _controller.value, 0),
              colors: [
                isDark ? const Color(0x14FFFFFF) : const Color(0x33FFFFFF),
                isDark ? const Color(0x33FFFFFF) : const Color(0x66FFFFFF),
                isDark ? const Color(0x14FFFFFF) : const Color(0x33FFFFFF),
              ],
            ).createShader(bounds);
          },
          child: widget.child ??
              Container(
                height: widget.height,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0x14FFFFFF)
                      : const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                ),
              ),
        );
      },
    );
  }
}
