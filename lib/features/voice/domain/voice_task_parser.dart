import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/voice/domain/parsed_voice_task.dart';

/// Deterministic, 100% offline parser turning Indonesian or English voice
/// transcripts into a structured [ParsedVoiceTask] draft.
abstract final class VoiceTaskParser {
  static final RegExp _englishHintRegex = RegExp(
    r'\b(remind\s+me|tomorrow|today|tonight|next\s+week|monday|tuesday|wednesday|thursday|friday|saturday|sunday|urgent|important|high\s+priority|add\s+(?:a\s+)?task|create\s+(?:a\s+)?task|please)\b',
    caseSensitive: false,
  );

  static final RegExp _reminderIntentRegex = RegExp(
    r'\b(ingatkan|ingetin|pengingat|remind\s+me|reminder)\b',
    caseSensitive: false,
  );

  static final RegExp _urgentCueRegex = RegExp(
    r'\b(?:prioritas\s+mendesak|super\s+penting|mendesak|darurat|urgent|asap|segera)\b',
    caseSensitive: false,
  );

  static final RegExp _importantCueRegex = RegExp(
    r'\b(?:prioritas\s+tinggi|high\s+priority|penting|important)\b',
    caseSensitive: false,
  );

  // Order matters: multi-word phrases before single words.
  static final RegExp _relativeDateRegex = RegExp(
    r'\b(?:hari\s+ini|malam\s+ini|besok\s+(?:pagi|siang|sore|malam)|lusa\s+(?:pagi|siang|sore|malam)|minggu\s+depan|next\s+week|day\s+after\s+tomorrow|tomorrow\s+(?:morning|afternoon|evening|night)|besok|lusa|today|tomorrow|tonight)\b',
    caseSensitive: false,
  );

  static final RegExp _weekdayRegex = RegExp(
    r'\b(?:(?:pada|di)\s+)?(?:(next|depan)\s+)?(?:(?:hari)\s+)?(senin|selasa|rabu|kamis|jumat|sabtu|minggu|monday|mon|tuesday|tue|tues|wednesday|wed|thursday|thu|thur|thurs|friday|fri|saturday|sat|sunday|sun)(?:\s+(depan|next))?\b',
    caseSensitive: false,
  );

  // Indonesian clock expressions: jam 7 pagi, pukul 14.30, jam 8 malam, jam 5
  static final RegExp _indoTimeRegex = RegExp(
    r'\b(?:pada\s+)?(?:jam|pukul)\s+(\d{1,2})(?:[:.](\d{2}))?\s*(pagi|siang|sore|petang|malam|am|pm|wib|wita|wit)?\b',
    caseSensitive: false,
  );

  // English meridiem expressions: at 5 pm, 9:15 a.m., 10pm
  static final RegExp _englishMeridiemTimeRegex = RegExp(
    r'\b(?:(?:at|by|around)\s+)?(\d{1,2})(?:[:.](\d{2}))?\s*(a\.?m\.?|p\.?m\.?)\b',
    caseSensitive: false,
  );

  // Bare "at 14:30" or 24-hour "14:30"
  static final RegExp _colonTimeRegex = RegExp(
    r'\b(?:(?:at|by)\s+)?([01]?\d|2[0-3]):([0-5]\d)\b',
    caseSensitive: false,
  );

  // Bare "at 7" (hours 1..23)
  static final RegExp _bareAtHourRegex = RegExp(
    r'\b(?:at|by)\s+(\d{1,2})\b',
    caseSensitive: false,
  );

  static final RegExp _leadingFillerRegex = RegExp(
    r'^(?:(?:tolong|mohon|please)(?:\s+|$))*(?:(?:ingatkan|ingetin|buatkan|buatin|tambahkan|tambah|catatkan|catat|bikinkan|bikin|jadwalkan)(?:\s+(?:aku|saya|gue|gw|kami))?(?:\s+(?:tugas|task|jadwal|pengingat|reminder))?(?:\s+(?:untuk|buat|tentang|soal))?(?:\s+|$)|(?:remind\s+me(?:\s+to)?(?:\s+|$))|(?:(?:add|create)\s+(?:a\s+)?(?:new\s+)?(?:task|reminder)(?:\s+(?:to|for))?(?:\s+|$))|(?:new\s+task(?:\s+|$)))',
    caseSensitive: false,
  );

  static final RegExp _trailingConnectorRegex = RegExp(
    r'[\s,;:-]+(?:(?:untuk|buat|pada|di|jam|pukul|sekitar|at|on|by|for|to|around|deadline|tenggat)\s*)+$',
    caseSensitive: false,
  );

  static final RegExp _leadingConnectorRegex = RegExp(
    r'^(?:(?:untuk|buat|pada|di|to|for|at|on)\s+)+',
    caseSensitive: false,
  );

  static final RegExp _trivialOnlyRegex = RegExp(
    r'^(?:tolong|mohon|please|remind|ingatkan|ingetin|buatkan|buatin|tambahkan|tambah|catatkan|catat|bikinkan|bikin|jadwalkan|add|create|new|tugas|task|jadwal|pengingat|reminder|aku|saya|gue|gw|kami|me|to|for|a|an|the|untuk|buat|tentang|soal|di|ke|ya|eh|um|uh|anu)$',
    caseSensitive: false,
  );

  static final Map<String, int> _weekdayMap = {
    'senin': DateTime.monday,
    'monday': DateTime.monday,
    'mon': DateTime.monday,
    'selasa': DateTime.tuesday,
    'tuesday': DateTime.tuesday,
    'tue': DateTime.tuesday,
    'tues': DateTime.tuesday,
    'rabu': DateTime.wednesday,
    'wednesday': DateTime.wednesday,
    'wed': DateTime.wednesday,
    'kamis': DateTime.thursday,
    'thursday': DateTime.thursday,
    'thu': DateTime.thursday,
    'thur': DateTime.thursday,
    'thurs': DateTime.thursday,
    'jumat': DateTime.friday,
    'friday': DateTime.friday,
    'fri': DateTime.friday,
    'sabtu': DateTime.saturday,
    'saturday': DateTime.saturday,
    'sat': DateTime.saturday,
    'minggu': DateTime.sunday,
    'sunday': DateTime.sunday,
    'sun': DateTime.sunday,
  };

  /// Returns `true` when [rawTranscript] contains only starter/filler phrases
  /// (e.g. `"remind me"`, `"remind me to"`, `"ingatkan aku"`, `"tolong ingatkan"`,
  /// `"buatkan tugas"`, `"create a task"`) or yields an empty/trivial core title
  /// after removing fillers and date/time/priority cues.
  static bool isFillerOnlyOrIncomplete(String rawTranscript) {
    final raw = rawTranscript.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (raw.isEmpty) return true;
    final core = _extractCoreEntities(raw, DateTime(2026, 1, 1)).strippedTitle;
    if (core.isEmpty || core.length < 2) return true;
    if (_trivialOnlyRegex.hasMatch(core)) return true;
    return false;
  }

  /// Parses [rawTranscript] into a structured [ParsedVoiceTask].
  /// All dates/times resolve relative to [now] (defaults to `DateTime.now()`).
  static ParsedVoiceTask parse(
    String rawTranscript, {
    DateTime? now,
  }) {
    final localNow = (now ?? DateTime.now()).toLocal();
    final raw = rawTranscript.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (raw.isEmpty) {
      return const ParsedVoiceTask(
        rawTranscript: '',
        title: '',
      );
    }

    final language = _englishHintRegex.hasMatch(raw) ? 'en' : 'id';
    final hasReminderIntent = _reminderIntentRegex.hasMatch(raw);
    final extracted = _extractCoreEntities(raw, localNow);

    // 5. Combine date and time into final local DateTime
    DateTime? dueAtLocal;
    var hasExplicitTime = false;
    final parsedTime = extracted.parsedTime;
    final targetDate = extracted.targetDate;
    final periodHintHour = extracted.periodHintHour;

    if (parsedTime != null) {
      hasExplicitTime = true;
      if (targetDate != null) {
        dueAtLocal = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          parsedTime.hour,
          parsedTime.minute,
        );
      } else {
        final todayCandidate = DateTime(
          localNow.year,
          localNow.month,
          localNow.day,
          parsedTime.hour,
          parsedTime.minute,
        );
        dueAtLocal = todayCandidate.isAfter(localNow)
            ? todayCandidate
            : todayCandidate.add(const Duration(days: 1));
      }
    } else if (targetDate != null) {
      if (periodHintHour != null) {
        hasExplicitTime = true;
        dueAtLocal = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          periodHintHour,
          0,
        );
      } else {
        hasExplicitTime = false;
        dueAtLocal = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          23,
          59,
        );
      }
    }

    // 6. Suggested reminder offset
    int? suggestedReminderOffsetMinutes;
    if (dueAtLocal != null && hasExplicitTime) {
      final minsUntil = dueAtLocal.difference(localNow).inMinutes;
      suggestedReminderOffsetMinutes = minsUntil >= 20 ? 15 : 0;
    } else if (dueAtLocal != null && hasReminderIntent) {
      suggestedReminderOffsetMinutes = 60;
    }

    final cleanedTitle = extracted.strippedTitle.isNotEmpty
        ? _capitalizeFirst(extracted.strippedTitle)
        : _capitalizeFirst(raw);

    return ParsedVoiceTask(
      rawTranscript: raw,
      title: cleanedTitle,
      dueAtLocal: dueAtLocal,
      hasExplicitTime: hasExplicitTime,
      priority: extracted.priority,
      suggestedReminderOffsetMinutes: suggestedReminderOffsetMinutes,
      detectedLanguage: language,
    );
  }

  static ({
    String strippedTitle,
    Priority priority,
    DateTime? targetDate,
    int? periodHintHour,
    ({int hour, int minute})? parsedTime,
  }) _extractCoreEntities(String raw, DateTime localNow) {
    var working = raw;

    // 1. Priority cues
    var priority = Priority.normal;
    if (_urgentCueRegex.hasMatch(working)) {
      priority = Priority.urgent;
      working = working.replaceAll(_urgentCueRegex, ' ');
    } else if (_importantCueRegex.hasMatch(working)) {
      priority = Priority.important;
      working = working.replaceAll(_importantCueRegex, ' ');
    }

    // 2. Relative dates (+ optional period hints like "besok pagi" / "tonight")
    DateTime? targetDate;
    int? periodHintHour;
    final relMatch = _relativeDateRegex.firstMatch(working);
    if (relMatch != null) {
      final token = relMatch.group(0)!.toLowerCase();
      final todayMidnight =
          DateTime(localNow.year, localNow.month, localNow.day);

      if (token.startsWith('hari ini') || token == 'today') {
        targetDate = todayMidnight;
      } else if (token == 'malam ini' || token == 'tonight') {
        targetDate = todayMidnight;
        periodHintHour = 20;
      } else if (token.startsWith('besok') || token.startsWith('tomorrow')) {
        targetDate = todayMidnight.add(const Duration(days: 1));
        periodHintHour = _extractPeriodHour(token);
      } else if (token.startsWith('lusa') || token == 'day after tomorrow') {
        targetDate = todayMidnight.add(const Duration(days: 2));
        periodHintHour = _extractPeriodHour(token);
      } else if (token == 'minggu depan' || token == 'next week') {
        targetDate = todayMidnight.add(const Duration(days: 7));
      }

      working = _stripMatch(working, relMatch);
    } else {
      // 3. Weekday matching ("hari Senin", "Friday", "next Monday", "Senin depan")
      final wdMatch = _weekdayRegex.firstMatch(working);
      if (wdMatch != null) {
        final preMod = wdMatch.group(1)?.toLowerCase();
        final dayToken = wdMatch.group(2)!.toLowerCase();
        final postMod = wdMatch.group(3)?.toLowerCase();
        final targetWeekday = _weekdayMap[dayToken];

        if (targetWeekday != null) {
          final forceNextWeek = preMod != null || postMod != null;
          var diff = (targetWeekday - localNow.weekday + 7) % 7;
          if (diff == 0 && forceNextWeek) {
            diff = 7;
          }
          // Default behavior: weekday names refer to upcoming occurrence (next week if today already matches).
          if (diff == 0) {
            diff = 7;
          }
          final todayMidnight =
              DateTime(localNow.year, localNow.month, localNow.day);
          targetDate = todayMidnight.add(Duration(days: diff));
        }

        working = _stripMatch(working, wdMatch);
      }
    }

    // 4. Time extraction
    ({int hour, int minute})? parsedTime;
    final indoMatch = _indoTimeRegex.firstMatch(working);
    if (indoMatch != null) {
      final rawHour = int.tryParse(indoMatch.group(1)!) ?? 0;
      final rawMin = int.tryParse(indoMatch.group(2) ?? '0') ?? 0;
      final meridiem = indoMatch.group(3)?.toLowerCase();
      if (rawHour >= 0 && rawHour <= 23 && rawMin >= 0 && rawMin <= 59) {
        final resolvedHour = _resolveHourWithMeridiem(rawHour, meridiem);
        parsedTime = (hour: resolvedHour, minute: rawMin);
        working = _stripMatch(working, indoMatch);
      }
    }

    if (parsedTime == null) {
      final enMeridiemMatch = _englishMeridiemTimeRegex.firstMatch(working);
      if (enMeridiemMatch != null) {
        final rawHour = int.tryParse(enMeridiemMatch.group(1)!) ?? 0;
        final rawMin = int.tryParse(enMeridiemMatch.group(2) ?? '0') ?? 0;
        final meridiem = enMeridiemMatch
            .group(3)!
            .toLowerCase()
            .replaceAll('.', '');
        if (rawHour >= 1 && rawHour <= 12 && rawMin >= 0 && rawMin <= 59) {
          final resolvedHour = _resolveHourWithMeridiem(rawHour, meridiem);
          parsedTime = (hour: resolvedHour, minute: rawMin);
          working = _stripMatch(working, enMeridiemMatch);
        }
      }
    }

    if (parsedTime == null) {
      final colonMatch = _colonTimeRegex.firstMatch(working);
      if (colonMatch != null) {
        final rawHour = int.tryParse(colonMatch.group(1)!) ?? 0;
        final rawMin = int.tryParse(colonMatch.group(2)!) ?? 0;
        if (rawHour >= 0 && rawHour <= 23 && rawMin >= 0 && rawMin <= 59) {
          parsedTime = (hour: rawHour, minute: rawMin);
          working = _stripMatch(working, colonMatch);
        }
      }
    }

    if (parsedTime == null) {
      final bareAtMatch = _bareAtHourRegex.firstMatch(working);
      if (bareAtMatch != null) {
        final rawHour = int.tryParse(bareAtMatch.group(1)!) ?? 0;
        if (rawHour >= 0 && rawHour <= 23) {
          parsedTime = (hour: rawHour, minute: 0);
          working = _stripMatch(working, bareAtMatch);
        }
      }
    }

    // 7. Strip leading/trailing fillers and clean title
    working = working.replaceAll(RegExp(r'\s+'), ' ').trim();
    for (var i = 0; i < 2; i++) {
      final next = working.replaceFirst(_leadingFillerRegex, '').trim();
      if (next == working) break;
      working = next;
    }
    working = working.replaceFirst(_leadingConnectorRegex, '').trim();
    working = working.replaceFirst(_trailingConnectorRegex, '').trim();
    working = working.replaceAll(RegExp(r'^[,;:.!?-]+|[,;:.!?-]+$'), '').trim();
    working = working.replaceAll(RegExp(r'\s+'), ' ');

    return (
      strippedTitle: working,
      priority: priority,
      targetDate: targetDate,
      periodHintHour: periodHintHour,
      parsedTime: parsedTime,
    );
  }

  static int? _extractPeriodHour(String phrase) {
    if (phrase.contains('pagi') || phrase.contains('morning')) return 8;
    if (phrase.contains('siang') || phrase.contains('noon')) return 13;
    if (phrase.contains('sore') || phrase.contains('afternoon')) return 16;
    if (phrase.contains('malam') ||
        phrase.contains('evening') ||
        phrase.contains('night')) {
      return 20;
    }
    return null;
  }

  static int _resolveHourWithMeridiem(int rawHour, String? meridiem) {
    if (meridiem == null || meridiem.isEmpty) return rawHour;
    switch (meridiem) {
      case 'pagi':
      case 'am':
        return rawHour == 12 ? 0 : rawHour;
      case 'siang':
        if (rawHour >= 1 && rawHour <= 4) return rawHour + 12;
        return rawHour;
      case 'sore':
      case 'petang':
        if (rawHour >= 1 && rawHour <= 7) return rawHour + 12;
        return rawHour;
      case 'malam':
        if (rawHour == 12) return 0;
        if (rawHour >= 1 && rawHour <= 11) return rawHour + 12;
        return rawHour;
      case 'pm':
        return rawHour < 12 ? rawHour + 12 : rawHour;
      default:
        return rawHour;
    }
  }

  static String _stripMatch(String input, RegExpMatch match) {
    final before = input.substring(0, match.start);
    final after = input.substring(match.end);
    return '$before $after'.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
