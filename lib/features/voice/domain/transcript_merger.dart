import 'dart:math' as math;

/// Pure deterministic word-boundary transcript merger that prevents overlapping
/// phrase duplication across continuous speech-recognizer segments and retries.
abstract final class TranscriptMerger {
  static final RegExp _edgePunctuationRegex = RegExp(
    r'''^[,.;:!?'"()-]+|[,.;:!?'"()-]+$''',
  );

  /// Merges [incoming] onto [committed] without duplicating overlapping prefix,
  /// suffix, or boundary words.
  static String merge(String committed, String incoming) {
    final cleanCommitted = committed.trim().replaceAll(RegExp(r'\s+'), ' ');
    final cleanIncoming = incoming.trim().replaceAll(RegExp(r'\s+'), ' ');

    if (cleanCommitted.isEmpty) return cleanIncoming;
    if (cleanIncoming.isEmpty) return cleanCommitted;

    final committedWords = cleanCommitted.split(' ');
    final incomingWords = cleanIncoming.split(' ');

    final committedNorm = committedWords.map(_normWord).toList(growable: false);
    final incomingNorm = incomingWords.map(_normWord).toList(growable: false);

    // Rule A: Exact suffix containment (committed already ends with incoming).
    if (incomingWords.length <= committedWords.length) {
      final start = committedWords.length - incomingWords.length;
      if (_sliceEquals(committedNorm, start, incomingNorm, 0, incomingWords.length)) {
        return cleanCommitted;
      }
    }

    // Rule B: Prefix superset expansion ("Create a test" + "create a test in English...").
    if (incomingWords.length > committedWords.length &&
        _sliceEquals(committedNorm, 0, incomingNorm, 0, committedWords.length)) {
      return [
        ...committedWords,
        ...incomingWords.sublist(committedWords.length),
      ].join(' ');
    }

    // Rule C: Longest suffix-of-committed == prefix-of-incoming boundary overlap.
    final maxOverlap = math.min(committedWords.length, incomingWords.length);
    for (var k = maxOverlap; k >= 1; k--) {
      final committedStart = committedWords.length - k;
      if (_sliceEquals(committedNorm, committedStart, incomingNorm, 0, k)) {
        final accept = k >= 2 || incomingNorm[0].length >= 3;
        if (accept) {
          return [
            ...committedWords,
            ...incomingWords.sublist(k),
          ].join(' ');
        }
      }
    }

    // Rule D: Disjoint continuation.
    return '$cleanCommitted $cleanIncoming';
  }

  static String _normWord(String word) {
    final stripped = word.toLowerCase().replaceAll(_edgePunctuationRegex, '');
    return stripped.isNotEmpty ? stripped : word.toLowerCase();
  }

  static bool _sliceEquals(
    List<String> a,
    int aStart,
    List<String> b,
    int bStart,
    int length,
  ) {
    for (var i = 0; i < length; i++) {
      if (a[aStart + i] != b[bStart + i]) return false;
    }
    return true;
  }
}
