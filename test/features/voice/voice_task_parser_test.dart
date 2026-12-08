import 'package:flutter_test/flutter_test.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/voice/domain/transcript_merger.dart';
import 'package:humint/features/voice/domain/voice_task_parser.dart';

void main() {
  // Anchor: Tuesday, 8 December 2026 at 10:00 local time.
  final anchorNow = DateTime(2026, 12, 8, 10, 0);

  group('VoiceTaskParser Offline ID + EN Parsing', () {
    test('parses Indonesian natural phrase with filler, tomorrow, evening hour, and important priority', () {
      final parsed = VoiceTaskParser.parse(
        'Ingatkan aku kumpulkan laporan jaringan besok jam 7 malam penting',
        now: anchorNow,
      );

      expect(parsed.rawTranscript,
          'Ingatkan aku kumpulkan laporan jaringan besok jam 7 malam penting');
      expect(parsed.title, 'Kumpulkan laporan jaringan');
      expect(parsed.priority, Priority.important);
      expect(parsed.hasExplicitTime, isTrue);
      expect(parsed.dueAtLocal, DateTime(2026, 12, 9, 19, 0));
      expect(parsed.suggestedReminderOffsetMinutes, 15);
      expect(parsed.detectedLanguage, 'id');
    });

    test('parses Indonesian pukul HH.MM, lusa, and urgent priority while preserving acronyms', () {
      final parsed = VoiceTaskParser.parse(
        'Tolong buatkan tugas mengerjakan LKS Matematika lusa pukul 14.30 mendesak',
        now: anchorNow,
      );

      expect(parsed.title, 'Mengerjakan LKS Matematika');
      expect(parsed.priority, Priority.urgent);
      expect(parsed.hasExplicitTime, isTrue);
      expect(parsed.dueAtLocal, DateTime(2026, 12, 10, 14, 30));
      expect(parsed.suggestedReminderOffsetMinutes, 15);
    });

    test('parses English remind me, tomorrow, 5 pm, and urgent cue', () {
      final parsed = VoiceTaskParser.parse(
        'Remind me to submit physics lab report tomorrow at 5 pm urgent',
        now: anchorNow,
      );

      expect(parsed.title, 'Submit physics lab report');
      expect(parsed.priority, Priority.urgent);
      expect(parsed.hasExplicitTime, isTrue);
      expect(parsed.dueAtLocal, DateTime(2026, 12, 9, 17, 0));
      expect(parsed.suggestedReminderOffsetMinutes, 15);
      expect(parsed.detectedLanguage, 'en');
    });

    test('parses Indonesian and English weekday names accurately', () {
      // Anchor is Tuesday Dec 8, 2026 -> Friday Dec 11, next Monday Dec 14.
      final fridayTask = VoiceTaskParser.parse(
        'Submit essay Friday at 9:15 am high priority',
        now: anchorNow,
      );
      expect(fridayTask.title, 'Submit essay');
      expect(fridayTask.priority, Priority.important);
      expect(fridayTask.dueAtLocal, DateTime(2026, 12, 11, 9, 15));

      final mondayTask = VoiceTaskParser.parse(
        'Presentasi PKL hari Senin jam 7 pagi',
        now: anchorNow,
      );
      expect(mondayTask.title, 'Presentasi PKL');
      expect(mondayTask.dueAtLocal, DateTime(2026, 12, 14, 7, 0));
    });

    test('parses relative dates without explicit clock time to 23:59', () {
      final today = VoiceTaskParser.parse(
        'Bayar iuran kelas hari ini',
        now: anchorNow,
      );
      expect(today.title, 'Bayar iuran kelas');
      expect(today.hasExplicitTime, isFalse);
      expect(today.dueAtLocal, DateTime(2026, 12, 8, 23, 59));
      expect(today.suggestedReminderOffsetMinutes, isNull);

      final nextWeek = VoiceTaskParser.parse(
        'Ingatkan aku bayar kas minggu depan',
        now: anchorNow,
      );
      expect(nextWeek.title, 'Bayar kas');
      expect(nextWeek.hasExplicitTime, isFalse);
      expect(nextWeek.dueAtLocal, DateTime(2026, 12, 15, 23, 59));
      expect(nextWeek.suggestedReminderOffsetMinutes, 60);
    });

    test('parses tonight / malam ini and rolls past time-only phrases to tomorrow', () {
      final tonight = VoiceTaskParser.parse(
        'Tonight finish math worksheet',
        now: anchorNow,
      );
      expect(tonight.title, 'Finish math worksheet');
      expect(tonight.hasExplicitTime, isTrue);
      expect(tonight.dueAtLocal, DateTime(2026, 12, 8, 20, 0));

      // At 10:00, "jam 8 pagi" (08:00) has already passed -> tomorrow 08:00.
      final pastTimeOnly = VoiceTaskParser.parse(
        'Baca modul jaringan jam 8 pagi',
        now: anchorNow,
      );
      expect(pastTimeOnly.title, 'Baca modul jaringan');
      expect(pastTimeOnly.dueAtLocal, DateTime(2026, 12, 9, 8, 0));

      // At 10:00, "jam 8 malam" (20:00) is still ahead -> today 20:00.
      final upcomingTimeOnly = VoiceTaskParser.parse(
        'Baca modul jaringan jam 8 malam',
        now: anchorNow,
      );
      expect(upcomingTimeOnly.dueAtLocal, DateTime(2026, 12, 8, 20, 0));
    });

    test('handles plain task phrases without dates and empty fallback safely', () {
      final plain = VoiceTaskParser.parse(
        'Membeli buku catatan baru',
        now: anchorNow,
      );
      expect(plain.title, 'Membeli buku catatan baru');
      expect(plain.dueAtLocal, isNull);
      expect(plain.priority, Priority.normal);
      expect(plain.suggestedReminderOffsetMinutes, isNull);

      final empty = VoiceTaskParser.parse('   ', now: anchorNow);
      expect(empty.title, '');
      expect(empty.rawTranscript, '');

      final fillerOnly = VoiceTaskParser.parse(
        'Ingatkan aku besok',
        now: anchorNow,
      );
      expect(fillerOnly.title, 'Ingatkan aku besok');
      expect(fillerOnly.dueAtLocal, DateTime(2026, 12, 9, 23, 59));
    });

    test('identifies filler-only and incomplete utterances accurately', () {
      const incompletePhrases = [
        '',
        '   ',
        'remind me',
        'remind me to',
        'please remind me',
        'ingatkan aku',
        'tolong ingatkan',
        'buatkan tugas',
        'create a task',
        'Ingatkan aku besok',
        'remind me tomorrow at 7am',
      ];

      for (final phrase in incompletePhrases) {
        expect(
          VoiceTaskParser.isFillerOnlyOrIncomplete(phrase),
          isTrue,
          reason: 'Expected "$phrase" to be treated as filler-only/incomplete',
        );
      }

      const completePhrases = [
        'remind me tomorrow at 7am study RPL',
        'Ingatkan aku belajar RPL besok jam 7 pagi',
        'Beli susu',
        'Submit essay Friday',
      ];

      for (final phrase in completePhrases) {
        expect(
          VoiceTaskParser.isFillerOnlyOrIncomplete(phrase),
          isFalse,
          reason: 'Expected "$phrase" to contain a meaningful task title',
        );
      }
    });

    test('parses multi-segment English utterance with remind me + study RPL', () {
      final parsed = VoiceTaskParser.parse(
        'remind me tomorrow at 7am study RPL',
        now: anchorNow,
      );

      expect(parsed.title, 'Study RPL');
      expect(parsed.dueAtLocal, DateTime(2026, 12, 9, 7, 0));
      expect(parsed.hasExplicitTime, isTrue);
      expect(parsed.suggestedReminderOffsetMinutes, 15);
      expect(parsed.detectedLanguage, 'en');
    });
  });

  group('TranscriptMerger Zero-Duplication Merging', () {
    test('deduplicates prefix superset expansion without doubling opening phrase', () {
      expect(
        TranscriptMerger.merge(
          'Create a test',
          'create a test in English assignment due in tomorrow',
        ),
        'Create a test in English assignment due in tomorrow',
      );
    });

    test('deduplicates multi-word and single-word suffix-prefix boundary overlap', () {
      expect(
        TranscriptMerger.merge(
          'Buatkan pengingat tugas bahasa',
          'tugas bahasa Indonesia jam 7 malam',
        ),
        'Buatkan pengingat tugas bahasa Indonesia jam 7 malam',
      );
      expect(
        TranscriptMerger.merge(
          'Remind me tomorrow',
          'tomorrow at 7am study RPL',
        ),
        'Remind me tomorrow at 7am study RPL',
      );
    });

    test('ignores exact suffix duplicates and joins disjoint clauses cleanly', () {
      expect(
        TranscriptMerger.merge('Create a test', 'create a test'),
        'Create a test',
      );
      expect(
        TranscriptMerger.merge('Remind me', 'tomorrow at 7am study RPL'),
        'Remind me tomorrow at 7am study RPL',
      );
    });
  });
}
