import 'dart:convert';
import 'package:http/http.dart' as http;

/// Represents one season/movie/OVA entry in a franchise's chronological watch order.
class FranchiseEntry {
  final int id;
  final String title;
  final String format; // TV, MOVIE, OVA, ONA, SPECIAL
  final int? year;
  final int? episodes;
  final String? cover;
  final String relationType; // CURRENT, PREQUEL, SEQUEL, SIDE_STORY

  const FranchiseEntry({
    required this.id,
    required this.title,
    this.format = 'TV',
    this.year,
    this.episodes,
    this.cover,
    this.relationType = 'CURRENT',
  });

  String shortLabel(int seasonIndex) {
    final fmt = format.toUpperCase();
    if (fmt == 'MOVIE') return 'Movie';
    if (fmt == 'OVA') return 'OVA';
    if (fmt == 'ONA') return 'ONA';
    if (fmt == 'SPECIAL') return 'Special';
    return 'Season $seasonIndex';
  }
}

/// Resolves the full chronological season chain (Season 1 -> Season 2 -> Season 3 -> Movies/OVAs)
/// for any AniList anime ID using PREQUEL / SEQUEL traversal with cycle safety and caching.
class FranchiseResolver {
  FranchiseResolver._();

  static const _endpoint = 'https://graphql.anilist.co';
  static final Map<int, List<FranchiseEntry>> _cache = {};

  /// Sorts entries chronologically by year (null years last), keeping original order on ties.
  static List<FranchiseEntry> sortChronologically(List<FranchiseEntry> entries) {
    final list = List<FranchiseEntry>.of(entries);
    list.sort((a, b) {
      final ay = a.year ?? 9999;
      final by = b.year ?? 9999;
      if (ay != by) return ay.compareTo(by);
      // Prefer TV before OVA/SPECIAL/MOVIE in the same year
      int rank(String f) => switch (f.toUpperCase()) {
            'TV' => 0,
            'ONA' => 1,
            'MOVIE' => 2,
            'OVA' => 3,
            _ => 4,
          };
      return rank(a.format).compareTo(rank(b.format));
    });
    return list;
  }

  /// Resolves up to [maxEntries] connected franchise seasons/entries starting at [anilistId].
  static Future<List<FranchiseEntry>> resolveFranchise(
    int anilistId, {
    int maxEntries = 10,
  }) async {
    if (_cache.containsKey(anilistId)) return _cache[anilistId]!;

    final visited = <int>{};
    final queue = <int>[anilistId];
    final entries = <int, FranchiseEntry>{};

    while (queue.isNotEmpty && entries.length < maxEntries) {
      final currentId = queue.removeAt(0);
      if (!visited.add(currentId)) continue;

      final node = await _fetchNode(currentId);
      if (node == null) continue;

      entries[currentId] = FranchiseEntry(
        id: currentId,
        title: node.title,
        format: node.format,
        year: node.year,
        episodes: node.episodes,
        cover: node.cover,
        relationType: currentId == anilistId ? 'CURRENT' : node.relationHint,
      );

      for (final rel in node.relations) {
        if (!visited.contains(rel.id) &&
            !queue.contains(rel.id) &&
            (entries.length + queue.length) < maxEntries * 2) {
          queue.add(rel.id);
        }
      }
    }

    final sorted = sortChronologically(entries.values.toList());
    // Cache result for every member ID in this franchise so switching seasons is instant!
    for (final e in sorted) {
      _cache[e.id] = sorted;
    }
    return sorted;
  }

  static Future<({
    String title,
    String format,
    int? year,
    int? episodes,
    String? cover,
    String relationHint,
    List<({int id, String relation})> relations,
  })?> _fetchNode(int id) async {
    try {
      const query = '''
        query (\$id: Int) {
          Media(id: \$id, type: ANIME) {
            id
            format
            seasonYear
            episodes
            title { english romaji }
            coverImage { large }
            relations {
              edges {
                relationType
                node {
                  id
                  type
                }
              }
            }
          }
        }
      ''';
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode({'query': query, 'variables': {'id': id}}),
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final media = data['data']?['Media'] as Map<String, dynamic>?;
      if (media == null) return null;

      final titleMap = media['title'] as Map<String, dynamic>? ?? {};
      final title = (titleMap['english'] ?? titleMap['romaji'] ?? 'Untitled').toString();
      final edges = (media['relations']?['edges'] as List?) ?? [];
      final rels = <({int id, String relation})>[];
      for (final edge in edges) {
        if (edge is! Map) continue;
        final relType = (edge['relationType'] ?? '').toString().toUpperCase();
        final node = edge['node'] as Map<String, dynamic>?;
        if (node == null || (node['type'] ?? '').toString().toUpperCase() != 'ANIME') continue;
        if (relType == 'PREQUEL' || relType == 'SEQUEL') {
          final nid = (node['id'] as num?)?.toInt();
          if (nid != null && nid > 0) {
            rels.add((id: nid, relation: relType));
          }
        }
      }

      return (
        title: title,
        format: (media['format'] ?? 'TV').toString(),
        year: (media['seasonYear'] as num?)?.toInt(),
        episodes: (media['episodes'] as num?)?.toInt(),
        cover: (media['coverImage']?['large'])?.toString(),
        relationHint: 'SEQUEL',
        relations: rels,
      );
    } catch (_) {
      return null;
    }
  }
}
