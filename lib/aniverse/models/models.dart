import 'package:flutter/material.dart';

class AnimeItem {
  final int malId;
  final int? anilistId;
  final String title;
  final String titleJapanese;
  final String type;
  final int? episodes;
  final double? score;
  final String status;
  final String year;
  final String synopsis;
  final List<String> genres;
  final List<String> studios;
  final String imageUrl;
  final String bannerUrl;
  final String trailerUrl;
  final bool isOpenLicense;
  final bool isArchive;
  final String? archiveId;
  final String? directUrl;
  final String? license;
  final String airingDay;
  final List<StreamingLink> streamingLinks;
  final String listCategory;

  const AnimeItem({
    required this.malId,
    this.anilistId,
    required this.title,
    this.titleJapanese = '',
    this.type = 'TV',
    this.episodes,
    this.score,
    this.status = 'Finished Airing',
    this.year = '',
    this.synopsis = '',
    this.genres = const [],
    this.studios = const [],
    this.imageUrl = '',
    this.bannerUrl = '',
    this.trailerUrl = '',
    this.isOpenLicense = false,
    this.isArchive = false,
    this.archiveId,
    this.directUrl,
    this.license,
    this.airingDay = 'Saturday',
    this.streamingLinks = const [],
    this.listCategory = 'watching',
  });

  AnimeItem copyWith({String? listCategory, String? directUrl, int? episodes}) {
    return AnimeItem(
      malId: malId,
      anilistId: anilistId,
      title: title,
      titleJapanese: titleJapanese,
      type: type,
      episodes: episodes ?? this.episodes,
      score: score,
      status: status,
      year: year,
      synopsis: synopsis,
      genres: genres,
      studios: studios,
      imageUrl: imageUrl,
      bannerUrl: bannerUrl,
      trailerUrl: trailerUrl,
      isOpenLicense: isOpenLicense,
      isArchive: isArchive,
      archiveId: archiveId,
      directUrl: directUrl ?? this.directUrl,
      license: license,
      airingDay: airingDay,
      streamingLinks: streamingLinks,
      listCategory: listCategory ?? this.listCategory,
    );
  }

  Map<String, dynamic> toJson() => {
        'malId': malId,
        'anilistId': anilistId,
        'title': title,
        'titleJapanese': titleJapanese,
        'type': type,
        'episodes': episodes,
        'score': score,
        'status': status,
        'year': year,
        'synopsis': synopsis,
        'genres': genres,
        'studios': studios,
        'imageUrl': imageUrl,
        'bannerUrl': bannerUrl,
        'trailerUrl': trailerUrl,
        'isOpenLicense': isOpenLicense,
        'isArchive': isArchive,
        'archiveId': archiveId,
        'directUrl': directUrl,
        'license': license,
        'airingDay': airingDay,
        'listCategory': listCategory,
      };

  factory AnimeItem.fromJson(Map<String, dynamic> json) => AnimeItem(
        malId: (json['malId'] as num?)?.toInt() ?? 0,
        anilistId: (json['anilistId'] as num?)?.toInt(),
        title: json['title'] as String? ?? 'Untitled',
        titleJapanese: json['titleJapanese'] as String? ?? '',
        type: json['type'] as String? ?? 'TV',
        episodes: (json['episodes'] as num?)?.toInt(),
        score: (json['score'] as num?)?.toDouble(),
        status: json['status'] as String? ?? '',
        year: json['year']?.toString() ?? '',
        synopsis: json['synopsis'] as String? ?? '',
        genres: (json['genres'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        studios: (json['studios'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        imageUrl: json['imageUrl'] as String? ?? '',
        bannerUrl: json['bannerUrl'] as String? ?? '',
        trailerUrl: json['trailerUrl'] as String? ?? '',
        isOpenLicense: json['isOpenLicense'] as bool? ?? false,
        isArchive: json['isArchive'] as bool? ?? false,
        archiveId: json['archiveId'] as String?,
        directUrl: json['directUrl'] as String?,
        license: json['license'] as String?,
        airingDay: json['airingDay'] as String? ?? 'Saturday',
        listCategory: json['listCategory'] as String? ?? 'watching',
      );
}

class StreamingLink {
  final String name;
  final String url;
  final String badge;

  const StreamingLink({required this.name, required this.url, this.badge = 'Official'});
}

class MangaItem {
  final int malId;
  final String title;
  final String titleJapanese;
  final String format;
  final int? chapters;
  final int? volumes;
  final double? score;
  final String status;
  final String synopsis;
  final List<String> genres;
  final String imageUrl;

  const MangaItem({
    required this.malId,
    required this.title,
    this.titleJapanese = '',
    this.format = 'MANGA',
    this.chapters,
    this.volumes,
    this.score,
    this.status = 'RELEASING',
    this.synopsis = '',
    this.genres = const [],
    this.imageUrl = '',
  });
}

class EpisodeItem {
  final int number;
  final String title;
  final String? directUrl;
  final bool isLocal;

  const EpisodeItem({
    required this.number,
    required this.title,
    this.directUrl,
    this.isLocal = false,
  });
}

class SkipTimes {
  final String source;
  final double? opStart;
  final double? opEnd;
  final double? edStart;
  final double? edEnd;

  const SkipTimes({
    required this.source,
    this.opStart,
    this.opEnd,
    this.edStart,
    this.edEnd,
  });
}

class SourcePlugin {
  final String id;
  final String name;
  final String type;
  final String description;
  final String urlTemplate;
  final List<String> languages;
  final bool enabled;
  final bool builtin;

  const SourcePlugin({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.urlTemplate,
    required this.languages,
    this.enabled = true,
    this.builtin = false,
  });

  SourcePlugin copyWith({bool? enabled}) => SourcePlugin(
        id: id,
        name: name,
        type: type,
        description: description,
        urlTemplate: urlTemplate,
        languages: languages,
        enabled: enabled ?? this.enabled,
        builtin: builtin,
      );

  String resolveUrl(String query) {
    return urlTemplate.replaceAll('{title}', Uri.encodeComponent(query));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'description': description,
        'urlTemplate': urlTemplate,
        'languages': languages,
        'enabled': enabled,
        'builtin': builtin,
      };

  factory SourcePlugin.fromJson(Map<String, dynamic> json) => SourcePlugin(
        id: json['id'] as String,
        name: json['name'] as String,
        type: json['type'] as String? ?? 'Custom',
        description: json['description'] as String? ?? '',
        urlTemplate: json['urlTemplate'] as String,
        languages: (json['languages'] as List?)?.map((e) => e.toString()).toList() ?? const ['en'],
        enabled: json['enabled'] as bool? ?? true,
        builtin: json['builtin'] as bool? ?? false,
      );
}

class DownloadItem {
  final String id;
  final String title;
  final String url;
  final String language;
  final String quality;
  final String status;

  const DownloadItem({
    required this.id,
    required this.title,
    required this.url,
    required this.language,
    required this.quality,
    this.status = 'Saved Offline',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'language': language,
        'quality': quality,
        'status': status,
      };

  factory DownloadItem.fromJson(Map<String, dynamic> json) => DownloadItem(
        id: json['id'] as String,
        title: json['title'] as String,
        url: json['url'] as String,
        language: json['language'] as String? ?? 'English',
        quality: json['quality'] as String? ?? '1080p HD',
        status: json['status'] as String? ?? 'Saved Offline',
      );
}

class AppColors {
  static const bg = Color(0xFF08080F);
  static const surface = Color(0xFF11111D);
  static const card = Color(0xFF151525);
  static const primary = Color(0xFF8B5CF6);
  static const pink = Color(0xFFEC4899);
  static const cyan = Color(0xFF06B6D4);
  static const success = Color(0xFF10B981);
  static const textMuted = Color(0xFF9AA0B8);
}

const List<Map<String, String>> kSupportedLanguages = [
  {'code': 'en', 'label': 'English', 'native': 'English'},
  {'code': 'ja', 'label': 'Japanese', 'native': '日本語'},
  {'code': 'hi', 'label': 'Hindi', 'native': 'हिन्दी'},
  {'code': 'ta', 'label': 'Tamil', 'native': 'தமிழ்'},
  {'code': 'te', 'label': 'Telugu', 'native': 'తెలుగు'},
  {'code': 'es', 'label': 'Spanish', 'native': 'Español'},
  {'code': 'fr', 'label': 'French', 'native': 'Français'},
  {'code': 'de', 'label': 'German', 'native': 'Deutsch'},
  {'code': 'ko', 'label': 'Korean', 'native': '한국어'},
  {'code': 'zh', 'label': 'Chinese', 'native': '中文'},
  {'code': 'pt', 'label': 'Portuguese', 'native': 'Português'},
  {'code': 'ar', 'label': 'Arabic', 'native': 'العربية'},
];

const List<String> kAllGenres = [
  'Action',
  'Adventure',
  'Comedy',
  'Drama',
  'Fantasy',
  'Horror',
  'Mystery',
  'Romance',
  'Sci-Fi',
  'Slice of Life',
  'Sports',
  'Supernatural',
  'Suspense',
  'Mecha',
  'Music',
  'Psychological',
  'Historical',
];

class HistoryEntry {
  final AnimeItem anime;
  final int lastEpisode;
  final String updatedAt;

  const HistoryEntry({
    required this.anime,
    required this.lastEpisode,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'anime': anime.toJson(),
        'lastEpisode': lastEpisode,
        'updatedAt': updatedAt,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        anime: AnimeItem.fromJson(json['anime'] as Map<String, dynamic>),
        lastEpisode: (json['lastEpisode'] as num?)?.toInt() ?? 1,
        updatedAt: json['updatedAt'] as String? ?? '',
      );
}

class WatchNote {
  final String id;
  final int episode;
  final String text;
  final String createdAt;

  const WatchNote({
    required this.id,
    required this.episode,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'episode': episode,
        'text': text,
        'createdAt': createdAt,
      };

  factory WatchNote.fromJson(Map<String, dynamic> json) => WatchNote(
        id: json['id'] as String,
        episode: (json['episode'] as num?)?.toInt() ?? 1,
        text: json['text'] as String? ?? '',
        createdAt: json['createdAt'] as String? ?? '',
      );
}

const List<Map<String, String>> kWatchlistCategories = [
  {'id': 'all', 'label': 'All Saved'},
  {'id': 'watching', 'label': 'Watching'},
  {'id': 'plan', 'label': 'Plan to Watch'},
  {'id': 'completed', 'label': 'Completed'},
  {'id': 'on_hold', 'label': 'On Hold'},
  {'id': 'dropped', 'label': 'Dropped'},
];
