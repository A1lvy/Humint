import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/motion/spring_curves.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/features/voice/data/voice_input_service.dart';
import 'package:humint/features/voice/data/voice_providers.dart';
import 'package:humint/features/voice/domain/transcript_merger.dart';
import 'package:humint/features/voice/domain/voice_task_parser.dart';
import 'package:humint/features/voice/presentation/voice_orb_visualizer.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Sleek AI-style full-screen voice listening overlay.
///
/// Uses a single steady-sigma `BackdropFilter` inside a `RepaintBoundary`
/// tuned for smooth 60fps rendering while respecting `reduceGlass` and
/// `disableAnimations`. Returns the captured transcript [String], or `null`
/// if cancelled.
class VoiceToTaskOverlay extends ConsumerStatefulWidget {
  const VoiceToTaskOverlay({
    super.key,
    this.reduceGlass = false,
    this.animation = const AlwaysStoppedAnimation<double>(1.0),
    this.initialLocaleId = 'id-ID',
  });

  final bool reduceGlass;
  final Animation<double> animation;
  final String initialLocaleId;

  static Future<String?> show(
    BuildContext context, {
    bool reduceGlass = false,
    String initialLocaleId = 'id-ID',
  }) {
    return showGeneralDialog<String?>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Close Voice Input',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (_, animation, __, ___) {
        return VoiceToTaskOverlay(
          reduceGlass: reduceGlass,
          animation: animation,
          initialLocaleId: initialLocaleId,
        );
      },
    );
  }

  @override
  ConsumerState<VoiceToTaskOverlay> createState() => _VoiceToTaskOverlayState();
}

class _VoiceToTaskOverlayState extends ConsumerState<VoiceToTaskOverlay> {
  static final ImageFilter _steadyBlurFilter =
      ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0);
  static const Duration _silenceFinalizeDelay = Duration(milliseconds: 3500);

  StreamSubscription<VoiceInputEvent>? _eventSub;
  Timer? _silenceTimer;

  late String _localeId;
  VoiceSessionStatus _status = VoiceSessionStatus.requestingPermission;
  double _soundLevel = 0.0;
  String _committedTranscript = '';
  String _currentSessionTranscript = '';
  String? _errorDetail;
  bool _hasRequestedPermissionOnce = false;
  bool _closed = false;

  bool get _isIndonesian => _localeId.toLowerCase().startsWith('id');

  String get _combinedTranscript =>
      TranscriptMerger.merge(_committedTranscript, _currentSessionTranscript);

  static String _normalizeLocale(String raw) {
    final cleaned = raw.trim().replaceAll('_', '-');
    if (cleaned.isEmpty) return 'id-ID';
    final lower = cleaned.toLowerCase();
    if (lower == 'id' ||
        lower == 'in' ||
        lower == 'id-id' ||
        lower == 'in-id') {
      return 'id-ID';
    }
    if (lower == 'en' || lower == 'en-us') {
      return 'en-US';
    }
    final parts = cleaned.split('-').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      final lang = parts[0].toLowerCase() == 'in' ? 'id' : parts[0].toLowerCase();
      return '$lang-${parts[1].toUpperCase()}';
    }
    return lower == 'in' ? 'id-ID' : lower;
  }

  void _appendCommittedSegment(String segment) {
    final trimmed = segment.trim();
    if (trimmed.isEmpty) return;
    _committedTranscript = TranscriptMerger.merge(_committedTranscript, trimmed);
  }

  String _defaultErrorCopy(VoiceSessionStatus status) {
    switch (status) {
      case VoiceSessionStatus.permissionDenied:
        return _isIndonesian
            ? 'Izinkan akses mikrofon agar Humint dapat mencatat tugasmu.'
            : 'Allow microphone access so Humint can capture your task.';
      case VoiceSessionStatus.unavailable:
        return _isIndonesian
            ? 'Pengenalan suara belum tersedia di perangkat ini.'
            : 'Speech recognition is not available on this device.';
      default:
        return _isIndonesian
            ? 'Suara belum terdengar jelas. Ketuk mikrofon lalu bicara kembali.'
            : "Didn't catch your voice clearly. Tap the mic and speak again.";
    }
  }

  @override
  void initState() {
    super.initState();
    _localeId = _normalizeLocale(widget.initialLocaleId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_closed) {
        _initializeVoiceCapture();
      }
    });
  }

  Future<void> _initializeVoiceCapture() async {
    final service = ref.read(voiceInputServiceProvider);
    _eventSub ??= service.events.listen(_handleVoiceEvent);

    final available = await service.isAvailable();
    if (!mounted || _closed) return;
    if (!available) {
      setState(() {
        _status = VoiceSessionStatus.unavailable;
        _errorDetail = _defaultErrorCopy(VoiceSessionStatus.unavailable);
      });
      return;
    }

    var granted = await service.hasPermission();
    if (!granted && mounted && !_closed) {
      setState(() {
        _status = VoiceSessionStatus.requestingPermission;
      });
      _hasRequestedPermissionOnce = true;
      granted = await service.requestPermission();
    }

    if (!mounted || _closed) return;
    if (!granted) {
      setState(() {
        _status = VoiceSessionStatus.permissionDenied;
        _errorDetail = _defaultErrorCopy(VoiceSessionStatus.permissionDenied);
      });
      return;
    }

    await _startCapture();
  }

  Future<void> _startCapture() async {
    final service = ref.read(voiceInputServiceProvider);
    setState(() {
      _status = VoiceSessionStatus.listening;
      _errorDetail = null;
    });
    final started = await service.startListening(
      localeId: _localeId,
      preferOffline: true,
    );
    if (!mounted || _closed) return;
    if (!started && _status == VoiceSessionStatus.listening) {
      setState(() {
        _status = VoiceSessionStatus.unavailable;
        _errorDetail = _isIndonesian
            ? 'Gagal memulai mikrofon. Ketuk mikrofon untuk mencoba lagi.'
            : 'Could not start microphone. Tap the mic to try again.';
      });
    }
  }

  void _handleVoiceEvent(VoiceInputEvent event) {
    if (!mounted || _closed) return;

    // Ignore live mic events while user explicitly paused / muted capture.
    if (_status == VoiceSessionStatus.muted) {
      return;
    }

    if (event.soundLevel != null) {
      setState(() {
        _soundLevel = event.soundLevel!;
      });
    }

    if (event.partialTranscript != null) {
      final incoming = event.partialTranscript!.trim();
      setState(() {
        _currentSessionTranscript = incoming;
        _errorDetail = null;
        if (_status != VoiceSessionStatus.processing) {
          _status = VoiceSessionStatus.listening;
        }
      });
      _scheduleSilenceFinalizeIfReady();
      return;
    }

    if (event.finalizedSegment != null) {
      final incoming = event.finalizedSegment!.trim();
      setState(() {
        _appendCommittedSegment(incoming);
        _currentSessionTranscript = '';
        _errorDetail = null;
        _status = VoiceSessionStatus.listening;
      });
      _scheduleSilenceFinalizeIfReady();
      return;
    }

    if (event.finalTranscript != null) {
      _silenceTimer?.cancel();
      final incoming = event.finalTranscript!.trim();
      if (incoming.isNotEmpty) {
        setState(() {
          _appendCommittedSegment(incoming);
          _currentSessionTranscript = '';
        });
      }
      final combined = _combinedTranscript;
      if (combined.isEmpty) {
        setState(() {
          _status = VoiceSessionStatus.error;
          _soundLevel = 0.0;
          _errorDetail = _defaultErrorCopy(VoiceSessionStatus.error);
        });
      } else if (VoiceTaskParser.isFillerOnlyOrIncomplete(combined)) {
        // Keep listening patiently when only a starter/filler was captured.
        setState(() {
          _status = VoiceSessionStatus.listening;
          _errorDetail = null;
        });
      } else {
        _finishWithTranscript(combined);
      }
      return;
    }

    if (event.status != null) {
      final nextStatus = event.status!;
      if (nextStatus == VoiceSessionStatus.muted) {
        _silenceTimer?.cancel();
        setState(() {
          _appendCommittedSegment(_currentSessionTranscript);
          _currentSessionTranscript = '';
          _status = VoiceSessionStatus.muted;
          _soundLevel = 0.0;
          _errorDetail = null;
        });
        return;
      }

      final isErr = nextStatus == VoiceSessionStatus.permissionDenied ||
          nextStatus == VoiceSessionStatus.unavailable ||
          nextStatus == VoiceSessionStatus.error;
      if (isErr) {
        _silenceTimer?.cancel();
        // Calm degraded pause: never flash an error wall if usable text is already captured.
        if (_combinedTranscript.isNotEmpty &&
            nextStatus != VoiceSessionStatus.permissionDenied) {
          setState(() {
            _appendCommittedSegment(_currentSessionTranscript);
            _currentSessionTranscript = '';
            _status = VoiceSessionStatus.muted;
            _soundLevel = 0.0;
            _errorDetail = null;
          });
          return;
        }
      }

      setState(() {
        _status = nextStatus;
        if (isErr) {
          _soundLevel = 0.0;
          _errorDetail =
              (event.errorMessage != null && event.errorMessage!.isNotEmpty)
                  ? event.errorMessage
                  : _defaultErrorCopy(nextStatus);
        }
      });
    }
  }

  void _scheduleSilenceFinalizeIfReady() {
    _silenceTimer?.cancel();
    final currentText = _combinedTranscript;
    if (currentText.isEmpty ||
        VoiceTaskParser.isFillerOnlyOrIncomplete(currentText)) {
      return;
    }
    _silenceTimer = Timer(_silenceFinalizeDelay, () {
      if (!mounted || _closed || _status == VoiceSessionStatus.muted) return;
      final text = _combinedTranscript;
      if (text.isNotEmpty && !VoiceTaskParser.isFillerOnlyOrIncomplete(text)) {
        unawaited(_confirmNow());
      }
    });
  }

  Future<void> _handleMicOrOrbTap() async {
    if (_closed) return;
    final service = ref.read(voiceInputServiceProvider);
    unawaited(HapticFeedback.selectionClick());

    if (_status == VoiceSessionStatus.permissionDenied) {
      await _handlePermissionOrRetryAction();
      return;
    }

    if (_status == VoiceSessionStatus.error ||
        _status == VoiceSessionStatus.unavailable) {
      _committedTranscript = _combinedTranscript;
      _currentSessionTranscript = '';
      _errorDetail = null;
      await _initializeVoiceCapture();
      _scheduleSilenceFinalizeIfReady();
      return;
    }

    if (_status == VoiceSessionStatus.muted ||
        _status == VoiceSessionStatus.idle) {
      // Preserve text captured before pausing, then resume fresh listening.
      _committedTranscript = _combinedTranscript;
      _currentSessionTranscript = '';
      await _startCapture();
      _scheduleSilenceFinalizeIfReady();
      return;
    }

    _silenceTimer?.cancel();
    _committedTranscript = _combinedTranscript;
    _currentSessionTranscript = '';
    setState(() {
      _status = VoiceSessionStatus.muted;
      _soundLevel = 0.0;
      _errorDetail = null;
    });
    await service.cancelListening();
  }

  Future<void> _confirmNow() async {
    if (_closed) return;
    final text = _combinedTranscript;
    if (text.isEmpty) return;
    _silenceTimer?.cancel();
    unawaited(HapticFeedback.mediumImpact());
    unawaited(ref.read(voiceInputServiceProvider).cancelListening());
    _finishWithTranscript(text);
  }

  void _finishWithTranscript(String transcript) {
    if (_closed || !mounted) return;
    _closed = true;
    _silenceTimer?.cancel();
    Navigator.of(context).pop(transcript.trim());
  }

  Future<void> _cancelAndClose() async {
    if (_closed) return;
    _closed = true;
    _silenceTimer?.cancel();
    unawaited(HapticFeedback.lightImpact());
    unawaited(ref.read(voiceInputServiceProvider).cancelListening());
    if (mounted) {
      Navigator.of(context).pop(null);
    }
  }

  Future<void> _switchLocale() async {
    if (_closed) return;
    unawaited(HapticFeedback.selectionClick());
    final nextLocale = _localeId == 'id-ID' ? 'en-US' : 'id-ID';
    setState(() {
      _localeId = nextLocale;
      _errorDetail = _status == VoiceSessionStatus.permissionDenied
          ? _defaultErrorCopy(VoiceSessionStatus.permissionDenied)
          : null;
    });
    if (_status == VoiceSessionStatus.listening ||
        _status == VoiceSessionStatus.error ||
        _status == VoiceSessionStatus.unavailable) {
      _committedTranscript = _combinedTranscript;
      _currentSessionTranscript = '';
      _silenceTimer?.cancel();
      await ref.read(voiceInputServiceProvider).cancelListening();
      await _startCapture();
      _scheduleSilenceFinalizeIfReady();
    }
  }

  Future<void> _handlePermissionOrRetryAction() async {
    final service = ref.read(voiceInputServiceProvider);
    if (_status == VoiceSessionStatus.permissionDenied) {
      if (!_hasRequestedPermissionOnce) {
        _hasRequestedPermissionOnce = true;
        final granted = await service.requestPermission();
        if (!mounted || _closed) return;
        if (granted) {
          await _startCapture();
          return;
        }
      }
      await service.openAppSettings();
      return;
    }
    await _initializeVoiceCapture();
  }

  String _statusLabelText() {
    switch (_status) {
      case VoiceSessionStatus.requestingPermission:
        return _isIndonesian
            ? 'Menyiapkan mikrofon...'
            : 'Preparing microphone...';
      case VoiceSessionStatus.listening:
        return _isIndonesian ? 'Mendengarkan...' : 'Listening...';
      case VoiceSessionStatus.muted:
        if (_combinedTranscript.isNotEmpty) {
          return _isIndonesian
              ? 'Dijeda · Ketuk ✓ atau mikrofon'
              : 'Paused · Tap ✓ or mic';
        }
        return _isIndonesian ? 'Dijeda' : 'Paused';
      case VoiceSessionStatus.processing:
        return _isIndonesian ? 'Memproses...' : 'Processing...';
      case VoiceSessionStatus.permissionDenied:
        return _isIndonesian
            ? 'Akses mikrofon diperlukan'
            : 'Microphone access needed';
      case VoiceSessionStatus.unavailable:
        return _isIndonesian
            ? 'Layanan suara belum tersedia'
            : 'Speech service unavailable';
      case VoiceSessionStatus.error:
        return _isIndonesian
            ? 'Ketuk mikrofon untuk coba lagi'
            : 'Tap mic to try again';
      case VoiceSessionStatus.idle:
        return _isIndonesian ? 'Siap' : 'Ready';
    }
  }

  String _micButtonTooltip() {
    if (_status == VoiceSessionStatus.permissionDenied) {
      return _isIndonesian ? 'Aktifkan mikrofon' : 'Allow microphone';
    }
    if (_status == VoiceSessionStatus.error ||
        _status == VoiceSessionStatus.unavailable) {
      return _isIndonesian ? 'Coba lagi' : 'Try again';
    }
    if (_status == VoiceSessionStatus.muted ||
        _status == VoiceSessionStatus.idle) {
      return _isIndonesian ? 'Lanjutkan bicara' : 'Resume speaking';
    }
    return _isIndonesian ? 'Jeda mikrofon' : 'Pause microphone';
  }

  @override
  void dispose() {
    _silenceTimer?.cancel();
    _eventSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool useBlur = !widget.reduceGlass && !disableAnimations;
    final double bottomPadding = MediaQuery.paddingOf(context).bottom;
    final String transcript = _combinedTranscript;
    final bool canConfirm = transcript.isNotEmpty;
    final bool isMuted = _status == VoiceSessionStatus.muted;
    final bool isErrorState = _status == VoiceSessionStatus.permissionDenied ||
        _status == VoiceSessionStatus.unavailable ||
        _status == VoiceSessionStatus.error;
    final bool isActivelyListening =
        _status == VoiceSessionStatus.listening ||
            _status == VoiceSessionStatus.processing ||
            _status == VoiceSessionStatus.requestingPermission;

    final Widget scrim = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [
                  Color(0xB8080B10),
                  Color(0xEB070A0E),
                ]
              : const [
                  Color(0xC20E1319),
                  Color(0xEB090C11),
                ],
        ),
      ),
      child: const SizedBox.expand(),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_closed) {
          unawaited(_cancelAndClose());
        }
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): () {
            unawaited(_cancelAndClose());
          },
        },
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              // 1. Single-layer frosted blur backdrop (60fps safe via Opacity fade).
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: widget.animation,
                    builder: (_, __) {
                      final double opacity = widget.animation.value.clamp(0.0, 1.0);
                      if (opacity <= 0.01) return const SizedBox.expand();
                      final Widget backdrop = useBlur
                          ? BackdropFilter(
                              filter: _steadyBlurFilter,
                              child: scrim,
                            )
                          : scrim;
                      return Opacity(opacity: opacity, child: backdrop);
                    },
                  ),
                ),
              ),

              // 2. Foreground Voice UI
              Positioned.fill(
                child: SafeArea(
                  bottom: false,
                  child: FadeTransition(
                    opacity: disableAnimations
                        ? const AlwaysStoppedAnimation<double>(1.0)
                        : CurvedAnimation(
                            parent: widget.animation,
                            curve: SpringCurves.standardCurve,
                          ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24.0,
                        16.0,
                        24.0,
                        bottomPadding + 28.0,
                      ),
                      child: Column(
                        children: [
                          // Top row: subtle locale pill (ID / EN)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _LocaleToggleChip(
                                key: const ValueKey('voice-locale-toggle'),
                                localeId: _localeId,
                                onTap: () => unawaited(_switchLocale()),
                              ),
                            ],
                          ),

                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Reactive center AI Voice Visualizer (tappable to pause/resume/retry)
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () =>
                                          unawaited(_handleMicOrOrbTap()),
                                      child: VoiceOrbVisualizer(
                                        key: const ValueKey(
                                            'voice-orb-visualizer'),
                                        amplitude: _soundLevel,
                                        isMuted: isMuted || isErrorState,
                                        isProcessing: _status ==
                                            VoiceSessionStatus.processing,
                                        disableAnimations: disableAnimations,
                                      ),
                                    ),
                                    const SizedBox(height: 18.0),

                                    // Status label
                                    Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        _statusLabelText(),
                                        key: const ValueKey(
                                            'voice-status-label'),
                                        textAlign: TextAlign.center,
                                        style: AppTextTheme.label(
                                          color: isMuted
                                              ? const Color(0xFFB5C0CC)
                                              : isErrorState
                                                  ? Colors.white
                                                      .withValues(alpha: 0.84)
                                                  : Colors.white
                                                      .withValues(alpha: 0.78),
                                        ).copyWith(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.35,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16.0),

                                    // Live partial transcript or calm sans-serif helper copy
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 72.0,
                                        maxWidth: 340.0,
                                      ),
                                      child: Center(
                                        child: AnimatedSwitcher(
                                          duration: disableAnimations
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 180),
                                          child: transcript.isNotEmpty
                                              ? Text(
                                                  transcript,
                                                  key: const ValueKey(
                                                      'voice-live-transcript'),
                                                  textAlign: TextAlign.center,
                                                  maxLines: 5,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTextTheme.title(
                                                          color: Colors.white)
                                                      .copyWith(
                                                    fontSize: 21.0,
                                                    height: 28.0 / 21.0,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                )
                                              : Text(
                                                  _errorDetail ??
                                                      (_isIndonesian
                                                          ? '"Ingatkan aku kerjakan LKS Matematika besok jam 7 malam"'
                                                          : '"Remind me to submit physics report tomorrow at 5 pm"'),
                                                  key: ValueKey(
                                                    isErrorState
                                                        ? 'voice-helper-message'
                                                        : 'voice-live-transcript',
                                                  ),
                                                  textAlign: TextAlign.center,
                                                  maxLines: 3,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTextTheme.body(
                                                    color: Colors.white
                                                        .withValues(
                                                      alpha: isErrorState
                                                          ? 0.72
                                                          : 0.56,
                                                    ),
                                                  ).copyWith(
                                                    fontSize: 14.5,
                                                    height: 21.0 / 14.5,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),

                                    if (transcript.isNotEmpty &&
                                        _status ==
                                            VoiceSessionStatus
                                                .permissionDenied &&
                                        _errorDetail != null) ...[
                                      const SizedBox(height: 10.0),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 320.0,
                                        ),
                                        child: Text(
                                          _errorDetail!,
                                          key: const ValueKey(
                                              'voice-helper-message'),
                                          textAlign: TextAlign.center,
                                          style: AppTextTheme.body(
                                            color: Colors.white
                                                .withValues(alpha: 0.64),
                                          ).copyWith(
                                            fontSize: 13.5,
                                            height: 19.0 / 13.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Minimalist bottom SafeArea circular frosted-glass controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _CircularGlassButton(
                                key: const ValueKey('voice-mute-button'),
                                icon: isMuted
                                    ? PhosphorIconsFill.microphoneSlash
                                    : PhosphorIconsFill.microphone,
                                tooltip: _micButtonTooltip(),
                                activeTint: !isActivelyListening
                                    ? AppColors.ember
                                    : Colors.white,
                                isHighlighted: !isActivelyListening,
                                onTap: () => unawaited(_handleMicOrOrbTap()),
                              ),
                              if (canConfirm) ...[
                                const SizedBox(width: 22.0),
                                _CircularGlassButton(
                                  key: const ValueKey('voice-confirm-button'),
                                  icon: PhosphorIconsBold.check,
                                  tooltip: _isIndonesian
                                      ? 'Gunakan teks ini'
                                      : 'Use transcript',
                                  activeTint: Colors.white,
                                  fillColor: AppColors.ember,
                                  onTap: () => unawaited(_confirmNow()),
                                ),
                              ],
                              const SizedBox(width: 22.0),
                              _CircularGlassButton(
                                key: const ValueKey('voice-close-button'),
                                icon: PhosphorIconsBold.x,
                                tooltip: _isIndonesian ? 'Tutup' : 'Close',
                                activeTint: Colors.white,
                                onTap: () => unawaited(_cancelAndClose()),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocaleToggleChip extends StatelessWidget {
  const _LocaleToggleChip({
    super.key,
    required this.localeId,
    required this.onTap,
  });

  final String localeId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isId = localeId.startsWith('id');
    return Semantics(
      button: true,
      label: isId
          ? 'Bahasa suara Indonesia. Ketuk untuk ganti ke Bahasa Inggris.'
          : 'Speech language English. Tap to switch to Indonesian.',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999.0),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48.0),
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999.0),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                PhosphorIconsRegular.globe,
                size: 15.0,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6.0),
              Text(
                isId ? 'ID · Bahasa Indonesia' : 'EN · English',
                style: AppTextTheme.label(color: Colors.white).copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircularGlassButton extends StatelessWidget {
  const _CircularGlassButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.activeTint,
    required this.onTap,
    this.isHighlighted = false,
    this.fillColor,
  });

  final IconData icon;
  final String tooltip;
  final Color activeTint;
  final VoidCallback onTap;
  final bool isHighlighted;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final Color effectiveFill = fillColor ??
        (isHighlighted
            ? const Color(0xF5F8FAFC)
            : Colors.white.withValues(alpha: 0.14));
    final Color borderColor = fillColor != null
        ? Colors.white.withValues(alpha: 0.45)
        : Colors.white.withValues(alpha: isHighlighted ? 0.9 : 0.28);

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Ink(
              width: 58.0,
              height: 58.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: effectiveFill,
                border: Border.all(color: borderColor, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x38000000),
                    blurRadius: 16.0,
                    offset: Offset(0.0, 6.0),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 24.0,
                color: activeTint,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
