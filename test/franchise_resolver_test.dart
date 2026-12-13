import 'package:flutter_test/flutter_test.dart';
import 'package:animestream/core/database/anilist/franchiseResolver.dart';

void main() {
  group('FranchiseResolver', () {
    test('sorts seasons chronologically by year and format', () {
      final entries = [
        const FranchiseEntry(id: 3, title: 'Show Season 2', format: 'TV', year: 2026, episodes: 12),
        const FranchiseEntry(id: 1, title: 'Show Season 1', format: 'TV', year: 2023, episodes: 28),
        const FranchiseEntry(id: 2, title: 'Show OVA', format: 'OVA', year: 2023, episodes: 1),
      ];

      final sorted = FranchiseResolver.sortChronologically(entries);
      expect(sorted.map((e) => e.id).toList(), equals([1, 2, 3]));
      expect(sorted[0].shortLabel(1), equals('Season 1'));
      expect(sorted[1].shortLabel(2), equals('OVA'));
      expect(sorted[2].shortLabel(2), equals('Season 2'));
    });
  });
}
