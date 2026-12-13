/// Pure-Dart title normalization and confidence scoring utility so AniVerse
/// never silently plays a wrong anime (e.g. matching "Dragon Ball Super" when
/// the user clicked "Dragon Ball Super: Beerus").
class TitleMatchResult {
  final Map<String, String?> item;
  final double score;
  final bool isExact;
  final bool isConfident;
  final String matchedAgainst;

  const TitleMatchResult({
    required this.item,
    required this.score,
    required this.isExact,
    required this.isConfident,
    required this.matchedAgainst,
  });
}

class TitleMatcher {
  TitleMatcher._();

  static const double confidenceThreshold = 0.72;

  static const Set<String> _stopWords = {
    'the',
    'a',
    'an',
    'of',
    'and',
    'to',
    'in',
    'on',
    'for',
    'no',
  };

  /// Normalizes a title for comparison: lowercase, strips trailing format/audio
  /// tags like `(TV)`, `(Sub)`, `(Dub)`, smart quotes, punctuation, and extra spaces.
  static String normalize(String input) {
    var s = input.toLowerCase().trim();
    // Convert smart quotes / dashes
    s = s
        .replaceAll(RegExp(r"[‘’`´]"), "'")
        .replaceAll(RegExp(r'[“”]'), '"')
        .replaceAll(RegExp(r'[–—]'), '-');
    // Strip trailing tags like (TV), (Dub), (Sub), [Uncensored]
    s = s.replaceAll(RegExp(r'\s*[\(\[](tv|sub|dub|subbed|dubbed|uncensored|raw|hd|1080p|720p)[\)\]]\s*$', caseSensitive: false), '');
    // Replace punctuation with spaces (preserve letters, digits, CJK/Unicode word chars)
    s = s.replaceAll(RegExp(r"[:\-_.,!?/\\()\[\]{}'\x22~·]+"), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  /// Extracts distinctive content tokens from a normalized title.
  static Set<String> _tokens(String normalized) {
    if (normalized.isEmpty) return {};
    return normalized
        .split(' ')
        .where((t) => t.isNotEmpty && !_stopWords.contains(t))
        .toSet();
  }

  /// Computes a similarity score in `[0.0, 1.0]` between a candidate title and
  /// a single reference target title.
  static ({double score, bool isExact}) scorePair(String candidate, String target) {
    final nc = normalize(candidate);
    final nt = normalize(target);
    if (nc.isEmpty || nt.isEmpty) return (score: 0.0, isExact: false);
    if (nc == nt) return (score: 1.0, isExact: true);

    final tc = _tokens(nc);
    final tt = _tokens(nt);
    if (tc.isEmpty || tt.isEmpty) return (score: 0.0, isExact: false);

    final common = tc.intersection(tt);
    if (common.isEmpty) return (score: 0.0, isExact: false);

    final recall = common.length / tt.length; // how much of target is present in candidate
    final precision = common.length / tc.length; // how much of candidate matches target
    var f1 = (2 * precision * recall) / (precision + recall);

    // Extract numeric/season tokens to prevent Season 1 <-> Season 2 mix-ups
    final targetNums = tt.where((t) => RegExp(r'^\d+$').hasMatch(t)).toSet();
    final candNums = tc.where((t) => RegExp(r'^\d+$').hasMatch(t)).toSet();
    if (targetNums != candNums) {
      f1 *= 0.65;
    }

    // Strongly penalize when candidate is MISSING distinctive target words
    // (e.g., "Dragon Ball Super" missing "beerus" for "Dragon Ball Super: Beerus")
    if (recall < 1.0) {
      final missingRatio = 1.0 - recall;
      f1 -= missingRatio * 0.45;
    }

    // Mild penalty when candidate has extra unrequested subtitle words
    if (precision < 1.0) {
      final extraRatio = 1.0 - precision;
      f1 -= extraRatio * 0.25;
    }

    final clamped = f1.clamp(0.0, 0.99);
    return (score: clamped, isExact: false);
  }

  /// Ranks provider search results against all known titles (`english`, `romaji`, `native`).
  static List<TitleMatchResult> rankResults(
    List<Map<String, String?>> results,
    List<String> targetTitles,
  ) {
    final cleanedTargets = targetTitles.map((t) => t.trim()).where((t) => t.isNotEmpty).toList();
    if (results.isEmpty || cleanedTargets.isEmpty) return [];

    final ranked = <TitleMatchResult>[];
    for (final item in results) {
      final candName = item['name'] ?? '';
      double bestScore = 0.0;
      bool bestExact = false;
      String bestTarget = cleanedTargets.first;

      for (final target in cleanedTargets) {
        final s = scorePair(candName, target);
        if (s.score > bestScore || (s.score == bestScore && s.isExact && !bestExact)) {
          bestScore = s.score;
          bestExact = s.isExact;
          bestTarget = target;
        }
      }

      ranked.add(
        TitleMatchResult(
          item: item,
          score: bestScore,
          isExact: bestExact,
          isConfident: bestExact || bestScore >= confidenceThreshold,
          matchedAgainst: bestTarget,
        ),
      );
    }

    ranked.sort((a, b) => b.score.compareTo(a.score));
    return ranked;
  }
}
