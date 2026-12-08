import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/features/voice/data/voice_input_service.dart';

/// Dependency-injected provider for [VoiceInputService].
/// Can be cleanly overridden in widget tests.
final voiceInputServiceProvider = Provider<VoiceInputService>((ref) {
  final service = MethodChannelVoiceInputService();
  ref.onDispose(service.dispose);
  return service;
});
