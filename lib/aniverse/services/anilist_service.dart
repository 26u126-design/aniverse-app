import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class AniListService {
  static const _endpoint = 'https://graphql.anilist.co';

  static const _animeFields = '''
    id idMal format episodes averageScore status seasonYear
    title { romaji english native }
    description(asHtml: false)
    genres
    coverImage { extraLarge large medium }
    bannerImage
    studios(isMain: true) { nodes { name } }
    trailer { id site }
    externalLinks { site url type }
  ''';

  static const _mangaFields = '''
    id idMal format chapters volumes averageScore status
    title { romaji english native }
    description(asHtml: false)
    genres
    coverImage { extraLarge large medium }
  ''';

  static const List<AnimeItem> openLicenseLibrary = [
    AnimeItem(
      malId: 900001,
      title: 'Sintel (Open Anime-Style Short)',
      type: 'Movie',
      episodes: 1,
      score: 8.6,
      status: 'Free Full Stream',
      year: '2010',
      license: 'Creative Commons BY 3.0 (Blender Foundation)',
      isOpenLicense: true,
      directUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',
      synopsis: 'A lonely young warrior named Sintel searches across dangerous lands to rescue her lost baby dragon friend Scales.',
      genres: ['Action', 'Adventure', 'Fantasy'],
      studios: ['Blender Studio'],
      trailerUrl: 'https://www.youtube.com/watch?v=eRsGyueVLvQ',
    ),
    AnimeItem(
      malId: 900002,
      title: 'Tears of Steel (Sci-Fi Short)',
      type: 'Movie',
      episodes: 1,
      score: 8.2,
      status: 'Free Full Stream',
      year: '2012',
      license: 'Creative Commons BY 3.0 (Blender Foundation)',
      isOpenLicense: true,
      directUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
      synopsis: 'In a futuristic Amsterdam, scientists and warriors stage a crucial moment from the past to stop a rogue AI.',
      genres: ['Action', 'Sci-Fi', 'Drama'],
      studios: ['Blender Studio'],
      trailerUrl: 'https://www.youtube.com/watch?v=R6MlUcmOul8',
    ),
    AnimeItem(
      malId: 900003,
      title: 'Big Buck Bunny (Open Animation)',
      type: 'Movie',
      episodes: 1,
      score: 8.0,
      status: 'Free Full Stream',
      year: '2008',
      license: 'Creative Commons BY 3.0 (Blender Foundation)',
      isOpenLicense: true,
      directUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      synopsis: 'A gentle giant rabbit defends forest creatures from three mischievous rodents.',
      genres: ['Comedy', 'Adventure', 'Slice of Life'],
      studios: ['Blender Studio'],
      trailerUrl: 'https://www.youtube.com/watch?v=YE7VzlLtp-4',
    ),
    AnimeItem(
      malId: 900004,
      title: 'Elephants Dream (Surreal Sci-Fi)',
      type: 'Movie',
      episodes: 1,
      score: 7.7,
      status: 'Free Full Stream',
      year: '2006',
      license: 'Creative Commons BY 2.5 (Blender Foundation)',
      isOpenLicense: true,
      directUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
      synopsis: 'Two travelers journey through a colossal, ever-shifting surreal mechanical labyrinth.',
      genres: ['Sci-Fi', 'Mystery', 'Psychological'],
      studios: ['Blender Studio'],
      trailerUrl: 'https://www.youtube.com/watch?v=eSyL8s8R08g',
    ),
  ];

  static const List<AnimeItem> fallbackAnime = [
    AnimeItem(
      malId: 52991,
      anilistId: 154587,
      title: "Frieren: Beyond Journey's End",
      type: 'TV',
      episodes: 28,
      score: 9.3,
      year: '2023',
      airingDay: 'Friday',
      synopsis: 'After a ten-year quest to defeat the Demon King, elf mage Frieren embarks on a quiet journey to understand humanity.',
      genres: ['Adventure', 'Drama', 'Fantasy'],
      studios: ['Madhouse'],
      imageUrl: 'https://cdn.myanimelist.net/images/anime/1015/138006l.jpg',
    ),
    AnimeItem(
      malId: 16498,
      anilistId: 16498,
      title: 'Attack on Titan',
      type: 'TV',
      episodes: 25,
      score: 8.55,
      year: '2013',
      airingDay: 'Sunday',
      synopsis: 'Humanity lives inside walled cities to survive gigantic Titans. Eren Yeager vows to reclaim the world.',
      genres: ['Action', 'Drama', 'Suspense'],
      studios: ['Wit Studio'],
      imageUrl: 'https://cdn.myanimelist.net/images/anime/10/47347l.jpg',
    ),
    AnimeItem(
      malId: 5114,
      anilistId: 5114,
      title: 'Fullmetal Alchemist: Brotherhood',
      type: 'TV',
      episodes: 64,
      score: 9.1,
      year: '2009',
      airingDay: 'Sunday',
      synopsis: "Brothers Edward and Alphonse Elric search for the Philosopher's Stone to restore their bodies.",
      genres: ['Action', 'Adventure', 'Fantasy'],
      studios: ['Bones'],
      imageUrl: 'https://cdn.myanimelist.net/images/anime/1208/94745l.jpg',
    ),
    AnimeItem(
      malId: 21,
      anilistId: 21,
      title: 'One Piece',
      type: 'TV',
      episodes: 1122,
      score: 8.72,
      status: 'Currently Airing',
      year: '1999',
      airingDay: 'Sunday',
      synopsis: 'Monkey D. Luffy sets sail across the Grand Line in search of the legendary treasure One Piece.',
      genres: ['Action', 'Adventure', 'Fantasy'],
      studios: ['Toei Animation'],
      imageUrl: 'https://cdn.myanimelist.net/images/anime/1244/138851l.jpg',
    ),
  ];

  static const List<MangaItem> fallbackManga = [
    MangaItem(
      malId: 2,
      title: 'Berserk',
      chapters: 376,
      volumes: 42,
      score: 9.47,
      genres: ['Action', 'Adventure', 'Fantasy'],
      synopsis: 'A lone mercenary named Guts wanders a brutal dark fantasy realm.',
      imageUrl: 'https://cdn.myanimelist.net/images/manga/1/157897l.jpg',
    ),
    MangaItem(
      malId: 13,
      title: 'One Piece',
      chapters: 1120,
      volumes: 109,
      score: 9.22,
      genres: ['Action', 'Adventure', 'Fantasy'],
      synopsis: 'Monkey D. Luffy sails the Grand Line to become King of the Pirates.',
      imageUrl: 'https://cdn.myanimelist.net/images/manga/2/253146l.jpg',
    ),
    MangaItem(
      malId: 656,
      title: 'Vagabond',
      chapters: 327,
      volumes: 37,
      score: 9.25,
      genres: ['Action', 'Drama', 'Historical'],
      synopsis: 'Shinmen Takezo embarks on a legend-defining path as Miyamoto Musashi.',
      imageUrl: 'https://cdn.myanimelist.net/images/manga/1/259070l.jpg',
    ),
  ];

  static Future<Map<String, dynamic>?> _post(String query, Map<String, dynamic> variables) async {
    try {
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode({'query': query, 'variables': variables}),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return decoded['data'] as Map<String, dynamic>?;
      }
    } catch (_) {
      // Fallback handled by caller
    }
    return null;
  }

  static AnimeItem _mapAnime(Map<String, dynamic> m) {
    final titleObj = m['title'] as Map<String, dynamic>? ?? {};
    final coverObj = m['coverImage'] as Map<String, dynamic>? ?? {};
    final trailerObj = m['trailer'] as Map<String, dynamic>?;
    final trailerUrl = (trailerObj?['site'] == 'youtube' && trailerObj?['id'] != null)
        ? 'https://www.youtube.com/watch?v=${trailerObj!['id']}'
        : '';
    final links = ((m['externalLinks'] as List?) ?? [])
        .where((l) => (l as Map<String, dynamic>)['type'] == 'STREAMING')
        .map((l) {
          final map = l as Map<String, dynamic>;
          return StreamingLink(
            name: (map['site'] ?? 'Official').toString(),
            url: (map['url'] ?? '').toString(),
          );
        })
        .toList();

    return AnimeItem(
      malId: (m['idMal'] as num?)?.toInt() ?? (m['id'] as num?)?.toInt() ?? 0,
      anilistId: (m['id'] as num?)?.toInt(),
      title: (titleObj['english'] ?? titleObj['romaji'] ?? titleObj['native'] ?? 'Untitled').toString(),
      titleJapanese: (titleObj['native'] ?? '').toString(),
      type: (m['format'] ?? 'TV').toString(),
      episodes: (m['episodes'] as num?)?.toInt(),
      score: m['averageScore'] != null ? (m['averageScore'] as num).toDouble() / 10.0 : null,
      status: m['status'] == 'RELEASING' ? 'Currently Airing' : 'Finished Airing',
      year: (m['seasonYear'] ?? '').toString(),
      synopsis: (m['description'] ?? '').toString().replaceAll(RegExp(r'<[^>]+>'), ''),
      genres: ((m['genres'] as List?) ?? []).map((e) => e.toString()).toList(),
      studios: (((m['studios'] as Map?)?['nodes'] as List?) ?? []).map((s) => s['name'].toString()).toList(),
      imageUrl: (coverObj['extraLarge'] ?? coverObj['large'] ?? '').toString(),
      bannerUrl: (m['bannerImage'] ?? '').toString(),
      trailerUrl: trailerUrl,
      streamingLinks: links,
    );
  }

  static Future<List<AnimeItem>> fetchTrendingAnime({int perPage = 12}) async {
    final data = await _post(
      'query (\$p: Int) { Page(page: 1, perPage: \$p) { media(type: ANIME, sort: TRENDING_DESC, isAdult: false) { $_animeFields } } }',
      {'p': perPage},
    );
    final list = (data?['Page']?['media'] as List?) ?? [];
    if (list.isEmpty) return fallbackAnime;
    return list.map((e) => _mapAnime(e as Map<String, dynamic>)).toList();
  }

  static Future<List<AnimeItem>> fetchPopularAnime({int perPage = 12}) async {
    final data = await _post(
      'query (\$p: Int) { Page(page: 1, perPage: \$p) { media(type: ANIME, sort: POPULARITY_DESC, isAdult: false) { $_animeFields } } }',
      {'p': perPage},
    );
    final list = (data?['Page']?['media'] as List?) ?? [];
    if (list.isEmpty) return fallbackAnime.reversed.toList();
    return list.map((e) => _mapAnime(e as Map<String, dynamic>)).toList();
  }

  static Future<List<AnimeItem>> searchAnime({
    String query = '',
    String? genre,
    String? format,
    String sort = 'POPULARITY_DESC',
    int perPage = 18,
  }) async {
    final vars = <String, dynamic>{'p': perPage, 'sort': [sort]};
    if (query.trim().isNotEmpty) vars['search'] = query.trim();
    if (genre != null && genre.isNotEmpty) vars['genre'] = genre;
    if (format != null && format.isNotEmpty) vars['format'] = format;

    final data = await _post(
      '''query (\$p: Int, \$search: String, \$genre: String, \$format: MediaFormat, \$sort: [MediaSort]) {
        Page(page: 1, perPage: \$p) {
          media(type: ANIME, isAdult: false, search: \$search, genre: \$genre, format: \$format, sort: \$sort) {
            $_animeFields
          }
        }
      }''',
      vars,
    );
    final list = (data?['Page']?['media'] as List?) ?? [];
    if (list.isEmpty) {
      return [...openLicenseLibrary, ...fallbackAnime]
          .where((a) => query.isEmpty || a.title.toLowerCase().contains(query.toLowerCase()))
          .toList();
    }
    return list.map((e) => _mapAnime(e as Map<String, dynamic>)).toList();
  }

  static Future<List<MangaItem>> fetchManga({String search = '', int perPage = 16}) async {
    final vars = <String, dynamic>{
      'p': perPage,
      'sort': [search.trim().isNotEmpty ? 'POPULARITY_DESC' : 'TRENDING_DESC'],
    };
    if (search.trim().isNotEmpty) vars['search'] = search.trim();

    final data = await _post(
      '''query (\$p: Int, \$search: String, \$sort: [MediaSort]) {
        Page(page: 1, perPage: \$p) {
          media(type: MANGA, isAdult: false, search: \$search, sort: \$sort) {
            $_mangaFields
          }
        }
      }''',
      vars,
    );
    final list = (data?['Page']?['media'] as List?) ?? [];
    if (list.isEmpty) return fallbackManga;
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      final t = m['title'] as Map<String, dynamic>? ?? {};
      final c = m['coverImage'] as Map<String, dynamic>? ?? {};
      return MangaItem(
        malId: (m['idMal'] as num?)?.toInt() ?? (m['id'] as num?)?.toInt() ?? 0,
        title: (t['english'] ?? t['romaji'] ?? t['native'] ?? 'Untitled').toString(),
        titleJapanese: (t['native'] ?? '').toString(),
        format: (m['format'] ?? 'MANGA').toString(),
        chapters: (m['chapters'] as num?)?.toInt(),
        volumes: (m['volumes'] as num?)?.toInt(),
        score: m['averageScore'] != null ? (m['averageScore'] as num).toDouble() / 10.0 : null,
        status: (m['status'] ?? 'RELEASING').toString(),
        synopsis: (m['description'] ?? '').toString().replaceAll(RegExp(r'<[^>]+>'), ''),
        genres: ((m['genres'] as List?) ?? []).map((g) => g.toString()).toList(),
        imageUrl: (c['extraLarge'] ?? c['large'] ?? '').toString(),
      );
    }).toList();
  }
}
