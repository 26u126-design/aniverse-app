import 'package:flutter_test/flutter_test.dart';
import 'package:animestream/core/anime/providers/titleMatcher.dart';

void main() {
  group('TitleMatcher', () {
    test('rejects Dragon Ball Super when searching Dragon Ball Super: Beerus', () {
      final results = [
        {'name': 'Dragon Ball Super', 'alias': 'dbs'},
        {'name': 'Dragon Ball Z', 'alias': 'dbz'},
        {'name': 'Dragon Ball Super: Super Hero', 'alias': 'dbs-sh'},
      ];

      final ranked = TitleMatcher.rankResults(results, ['Dragon Ball Super: Beerus']);
      expect(ranked.first.isConfident, isFalse);
      expect(ranked.first.score, lessThan(TitleMatcher.confidenceThreshold));
    });

    test('picks Dragon Ball Super: Beerus (Sub) over Dragon Ball Super', () {
      final results = [
        {'name': 'Dragon Ball Super', 'alias': 'dbs'},
        {'name': 'Dragon Ball Super: Beerus (Sub)', 'alias': 'dbs-beerus'},
        {'name': 'Dragon Ball Z', 'alias': 'dbz'},
      ];

      final ranked = TitleMatcher.rankResults(results, ['Dragon Ball Super: Beerus']);
      expect(ranked.first.item['alias'], equals('dbs-beerus'));
      expect(ranked.first.isConfident, isTrue);
      expect(ranked.first.isExact, isTrue);
    });

    test('matches Frieren via romaji and prefers Season 1 over Season 2', () {
      final results = [
        {'name': "Frieren: Beyond Journey's End Season 2", 'alias': 'frieren-s2'},
        {'name': 'Sousou no Frieren', 'alias': 'frieren-s1'},
      ];

      final ranked = TitleMatcher.rankResults(
        results,
        ["Frieren: Beyond Journey’s End", 'Sousou no Frieren'],
      );
      expect(ranked.first.item['alias'], equals('frieren-s1'));
      expect(ranked.first.isExact, isTrue);
    });

    test('handles smart quotes, colons, and punctuation normalization', () {
      final s = TitleMatcher.scorePair(
        "Frieren Beyond Journey's End (TV)",
        "Frieren: Beyond Journey’s End",
      );
      expect(s.isExact, isTrue);
      expect(s.score, equals(1.0));
    });
  });
}
