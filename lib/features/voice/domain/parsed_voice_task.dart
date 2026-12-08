import 'package:flutter/foundation.dart';
import 'package:humint/features/tasks/domain/task.dart';

/// Immutable structured task draft extracted locally from a spoken transcript.
@immutable
class ParsedVoiceTask {
  const ParsedVoiceTask({
    required this.rawTranscript,
    required this.title,
    this.dueAtLocal,
    this.hasExplicitTime = false,
    this.priority = Priority.normal,
    this.suggestedReminderOffsetMinutes,
    this.detectedLanguage = 'id',
  });

  final String rawTranscript;
  final String title;
  final DateTime? dueAtLocal;
  final bool hasExplicitTime;
  final Priority priority;
  final int? suggestedReminderOffsetMinutes;
  final String detectedLanguage;
}
