import 'package:flutter/material.dart';

/// Full-screen startup splash overlay with a zoom-in and split-door reveal.
///
/// Matches the native Android splash (`#000000` background + centered official
/// Humint H monogram) and runs a coordinated ~1,400 ms four-stage sequence:
/// 1. Center zoom-in (0–400 ms): subtle fade-in and ease-out zoom from ~78% to
///    full enlarged size.
/// 2. Brief brand hold (400–500 ms): holds the complete enlarged monogram at
///    center before splitting.
/// 3. Split door opening (500–1,150 ms): splits vertically through the exact
///    center into left and right halves that slide symmetrically off-screen
///    like opening doors.
/// 4. Home screen reveal (700–1,400 ms): reveals the already-mounted initial
///    route through the center opening with a smooth fade and subtle 10 dp
///    upward settle, then disposes and removes the overlay completely.
class HumintSplashOverlay extends StatefulWidget {
  const HumintSplashOverlay({
    super.key,
    required this.child,
    this.enabled = true,
    this.duration = const Duration(milliseconds: 1400),
    this.onCompleted,
  });

  static const String logoAsset =
      'assets/Branding/humint_launcher_foreground.png';
  static const Color splashBackground = Color(0xFF000000);

  static const Key completeLogoKey = ValueKey('splash-logo-complete');
  static const Key leftHalfKey = ValueKey('splash-logo-left-half');
  static const Key rightHalfKey = ValueKey('splash-logo-right-half');
  static const Key leftDoorKey = ValueKey('splash-door-left');
  static const Key rightDoorKey = ValueKey('splash-door-right');

  final Widget child;
  final bool enabled;
  final Duration duration;
  final VoidCallback? onCompleted;

  @override
  State<HumintSplashOverlay> createState() => _HumintSplashOverlayState();
}

class _HumintSplashOverlayState extends State<HumintSplashOverlay>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  // Stage 1: Center Zoom-In (0–400 ms, t = 0.000..0.286)
  late final Animation<double> _introOpacity;
  late final Animation<double> _zoomScale;

  // Stage 2: Brief Brand Hold (400–500 ms, t = 0.286..0.357) -> static hold

  // Stage 3: Split Door Opening (500–1,150 ms, t = 0.357..0.821)
  late final Animation<double> _splitProgress;
  late final Animation<double> _halvesOpacity;

  // Stage 4: Home Screen Reveal (700–1,400 ms, t = 0.500..1.000)
  late final Animation<double> _centerScrimOpacity;
  late final Animation<double> _contentSettleY;

  bool _completed = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
      _completed = true;
      return;
    }

    final controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller = controller;

    // Subtle fade-in paired with the center zoom-in.
    _introOpacity = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.0, 0.22, curve: Curves.easeOut),
      ),
    );

    // Smooth ease-out zoom from 78% to 100% of enlarged final size (0–400 ms).
    _zoomScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.0, 0.286, curve: Curves.easeOutCubic),
      ),
    );

    // Symmetrical door + split-half opening after the 400–500 ms hold (500–1,150 ms).
    _splitProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.357, 0.821, curve: Curves.easeInOutCubic),
      ),
    );

    // Gentle opacity fade only as the separated halves reach the outer edges.
    _halvesOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.68, 0.86, curve: Curves.easeInCubic),
      ),
    );

    // Smooth reveal of the underlying route through the widening center opening.
    _centerScrimOpacity = Tween<double>(begin: 0.55, end: 0.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.500, 0.960, curve: Curves.easeOutCubic),
      ),
    );

    // Subtle 10 dp upward settle for the revealed initial route (700–1,400 ms).
    _contentSettleY = Tween<double>(begin: 10.0, end: 0.0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.500, 1.000, curve: Curves.easeOutCubic),
      ),
    );

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishSplash();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_completed || _started) return;
    _started = true;

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finishSplash());
      return;
    }

    precacheImage(const AssetImage(HumintSplashOverlay.logoAsset), context);
    _controller?.forward();
  }

  void _finishSplash() {
    if (_completed) return;
    _controller?.dispose();
    _controller = null;
    if (mounted) {
      setState(() => _completed = true);
    } else {
      _completed = true;
    }
    widget.onCompleted?.call();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  Widget _buildFullLogo(
    double logoSize, {
    Animation<double>? opacity,
  }) {
    return SizedBox(
      width: logoSize,
      height: logoSize,
      child: Image.asset(
        HumintSplashOverlay.logoAsset,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        opacity: opacity,
      ),
    );
  }

  Widget _buildLogoHalf({
    required double logoSize,
    required bool isLeft,
    Animation<double>? opacity,
  }) {
    return ClipRect(
      child: Align(
        alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
        widthFactor: 0.5,
        child: _buildFullLogo(logoSize, opacity: opacity),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_completed || controller == null) {
      return widget.child;
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    final halfScreenWidth = screenWidth / 2.0;
    // +20% enlarged logo size vs previous (0.52 -> 0.624), preserving 1:1 ratio and margins.
    final logoSize = (screenWidth * 0.624).clamp(220.0, 270.0);
    final halfLogoSize = logoSize / 2.0;
    // Travel distance ensures both halves and door panels clear the visible viewport.
    final maxDoorTravel = halfScreenWidth + halfLogoSize + 16.0;

    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) {
        final split = _splitProgress.value;
        final isSplitting = split > 0.0;
        final doorOffset = maxDoorTravel * split;
        final scrimAlpha = _centerScrimOpacity.value;
        final settleY = _contentSettleY.value;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Underlying initial route (Home, Onboarding, or deep link).
            Transform.translate(
              offset: Offset(0.0, settleY),
              child: child,
            ),

            // Split-door splash overlay.
            Positioned.fill(
              child: AbsorbPointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Subtle center scrim while opening so the reveal is smooth and natural.
                    if (isSplitting && scrimAlpha > 0.0)
                      ColoredBox(
                        color: HumintSplashOverlay.splashBackground
                            .withValues(alpha: scrimAlpha),
                      ),

                    // Left door panel (covers [0 .. W/2] and slides left).
                    Positioned(
                      left: 0.0,
                      top: 0.0,
                      bottom: 0.0,
                      // +1 dp overlap while closed prevents subpixel center hairline cracks.
                      width: halfScreenWidth + (isSplitting ? 0.0 : 1.0),
                      child: Transform.translate(
                        offset: Offset(-doorOffset, 0.0),
                        child: const ColoredBox(
                          key: HumintSplashOverlay.leftDoorKey,
                          color: HumintSplashOverlay.splashBackground,
                        ),
                      ),
                    ),

                    // Right door panel (covers [W/2 .. W] and slides right).
                    Positioned(
                      right: 0.0,
                      top: 0.0,
                      bottom: 0.0,
                      width: halfScreenWidth,
                      child: Transform.translate(
                        offset: Offset(doorOffset, 0.0),
                        child: const ColoredBox(
                          key: HumintSplashOverlay.rightDoorKey,
                          color: HumintSplashOverlay.splashBackground,
                        ),
                      ),
                    ),

                    // Stages 1 & 2: intact centered H monogram zooming in and holding.
                    if (!isSplitting)
                      Center(
                        child: Transform.scale(
                          key: HumintSplashOverlay.completeLogoKey,
                          scale: _zoomScale.value,
                          child: _buildFullLogo(
                            logoSize,
                            opacity: _introOpacity,
                          ),
                        ),
                      ),

                    // Stage 3: left and right H halves separate symmetrically off-screen.
                    if (isSplitting) ...[
                      Positioned(
                        left: halfScreenWidth - halfLogoSize,
                        top: 0.0,
                        bottom: 0.0,
                        child: Center(
                          child: Transform.translate(
                            offset: Offset(-doorOffset, 0.0),
                            child: SizedBox(
                              key: HumintSplashOverlay.leftHalfKey,
                              width: halfLogoSize,
                              height: logoSize,
                              child: _buildLogoHalf(
                                logoSize: logoSize,
                                isLeft: true,
                                opacity: _halvesOpacity,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: halfScreenWidth,
                        top: 0.0,
                        bottom: 0.0,
                        child: Center(
                          child: Transform.translate(
                            offset: Offset(doorOffset, 0.0),
                            child: SizedBox(
                              key: HumintSplashOverlay.rightHalfKey,
                              width: halfLogoSize,
                              height: logoSize,
                              child: _buildLogoHalf(
                                logoSize: logoSize,
                                isLeft: false,
                                opacity: _halvesOpacity,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
