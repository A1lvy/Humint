import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Lifecycle states for the Voice-to-Task speech capture overlay.
enum VoiceSessionStatus {
  idle,
  requestingPermission,
  listening,
  muted,
  processing,
  permissionDenied,
  unavailable,
  error,
}

/// Real-time event emitted by [VoiceInputService] during speech capture.
@immutable
class VoiceInputEvent {
  const VoiceInputEvent({
    this.partialTranscript,
    this.finalizedSegment,
    this.finalTranscript,
    this.soundLevel,
    this.status,
    this.errorMessage,
    this.isOnDevice = false,
  });

  final String? partialTranscript;
  final String? finalizedSegment;
  final String? finalTranscript;
  final double? soundLevel;
  final VoiceSessionStatus? status;
  final String? errorMessage;
  final bool isOnDevice;

  factory VoiceInputEvent.fromMap(Map<Object?, Object?> map) {
    final type = map['type'] as String?;
    final rawLevel = map['soundLevel'];
    final double? soundLevel = rawLevel is num ? rawLevel.toDouble().clamp(0.0, 1.0) : null;
    final bool onDevice = map['isOnDevice'] == true;

    switch (type) {
      case 'partial':
        return VoiceInputEvent(
          partialTranscript: map['text'] as String? ?? '',
          status: VoiceSessionStatus.listening,
          isOnDevice: onDevice,
        );
      case 'segment':
        return VoiceInputEvent(
          finalizedSegment: map['text'] as String? ?? '',
          status: VoiceSessionStatus.listening,
          isOnDevice: onDevice,
        );
      case 'final':
        return VoiceInputEvent(
          finalTranscript: map['text'] as String? ?? '',
          status: VoiceSessionStatus.processing,
          isOnDevice: onDevice,
        );
      case 'soundLevel':
        return VoiceInputEvent(
          soundLevel: soundLevel,
          isOnDevice: onDevice,
        );
      case 'status':
        return VoiceInputEvent(
          status: _parseStatus(map['status'] as String?),
          isOnDevice: onDevice,
        );
      case 'error':
        return VoiceInputEvent(
          status: _parseStatus(map['code'] as String?) ?? VoiceSessionStatus.error,
          errorMessage: map['message'] as String?,
          isOnDevice: onDevice,
        );
      default:
        return VoiceInputEvent(
          partialTranscript: map['partialTranscript'] as String?,
          finalTranscript: map['finalTranscript'] as String?,
          soundLevel: soundLevel,
          isOnDevice: onDevice,
        );
    }
  }

  static VoiceSessionStatus? _parseStatus(String? value) {
    switch (value) {
      case 'listening':
        return VoiceSessionStatus.listening;
      case 'muted':
      case 'paused':
        return VoiceSessionStatus.muted;
      case 'processing':
        return VoiceSessionStatus.processing;
      case 'permissionDenied':
      case 'permission_denied':
        return VoiceSessionStatus.permissionDenied;
      case 'unavailable':
        return VoiceSessionStatus.unavailable;
      case 'error':
        return VoiceSessionStatus.error;
      case 'idle':
        return VoiceSessionStatus.idle;
      default:
        return null;
    }
  }
}

/// Abstract platform contract for live speech-to-text capture.
/// Allows [VoiceToTaskOverlay] and widget tests to run deterministically without
/// touching real device microphones.
abstract class VoiceInputService {
  Stream<VoiceInputEvent> get events;

  Future<bool> isAvailable();

  Future<bool> hasPermission();

  Future<bool> requestPermission();

  Future<bool> startListening({
    required String localeId,
    bool preferOffline = true,
  });

  Future<void> stopListening();

  Future<void> cancelListening();

  Future<void> openAppSettings();

  void dispose();
}

/// MethodChannel / EventChannel implementation backed by native Android
/// SpeechRecognizer and iOS SFSpeechRecognizer + AVAudioEngine.
class MethodChannelVoiceInputService implements VoiceInputService {
  MethodChannelVoiceInputService();

  static const MethodChannel channel =
      MethodChannel('com.humint.app/voice_input');
  static const EventChannel eventChannel =
      EventChannel('com.humint.app/voice_input_events');

  final StreamController<VoiceInputEvent> _controller =
      StreamController<VoiceInputEvent>.broadcast();
  StreamSubscription<dynamic>? _nativeSubscription;
  bool _disposed = false;

  void _ensureListeningToNativeEvents() {
    if (_disposed || _nativeSubscription != null) return;
    try {
      _nativeSubscription = eventChannel.receiveBroadcastStream().listen(
        (dynamic raw) {
          if (_disposed || raw is! Map) return;
          _controller.add(VoiceInputEvent.fromMap(raw));
        },
        onError: (Object err) {
          if (_disposed) return;
          _controller.add(
            VoiceInputEvent(
              status: VoiceSessionStatus.error,
              errorMessage: err.toString(),
            ),
          );
        },
      );
    } on MissingPluginException {
      // Safe no-op in non-native tests.
    }
  }

  @override
  Stream<VoiceInputEvent> get events {
    _ensureListeningToNativeEvents();
    return _controller.stream;
  }

  @override
  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      final available = await channel.invokeMethod<bool>('isAvailable');
      return available == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    if (kIsWeb) return false;
    try {
      final granted = await channel.invokeMethod<bool>('hasPermission');
      return granted == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      final granted = await channel.invokeMethod<bool>('requestPermission');
      return granted == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> startListening({
    required String localeId,
    bool preferOffline = true,
  }) async {
    if (kIsWeb) return false;
    _ensureListeningToNativeEvents();
    try {
      final started = await channel.invokeMethod<bool>('startListening', {
        'localeId': localeId,
        'preferOffline': preferOffline,
      });
      return started == true;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      _controller.add(
        VoiceInputEvent(
          status: VoiceSessionStatus.error,
          errorMessage: e.message,
        ),
      );
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('stopListening');
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Safe no-op.
    }
  }

  @override
  Future<void> cancelListening() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('cancelListening');
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Safe no-op.
    }
  }

  @override
  Future<void> openAppSettings() async {
    if (kIsWeb) return;
    try {
      await channel.invokeMethod<void>('openAppSettings');
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Safe no-op.
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _nativeSubscription?.cancel();
    _nativeSubscription = null;
    _controller.close();
  }
}
