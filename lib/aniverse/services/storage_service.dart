import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class StorageService {
  static const _watchlistKey = 'av_watchlist_v1';
  static const _downloadsKey = 'av_downloads_v1';
  static const _pluginsKey = 'av_plugins_v1';
  static const _langKey = 'av_lang_v1';
  static const _subDubKey = 'av_subdub_v1';
  static const _watchedPrefix = 'av_watched_';
  static const _historyKey = 'av_history_v1';
  static const _notesPrefix = 'av_notes_';

  static const List<SourcePlugin> defaultPlugins = [
    SourcePlugin(
      id: 'muse-asia-yt',
      name: 'YouTube (Muse Asia / India)',
      type: 'Official Free',
      description: 'Legally licensed free full episodes with multi-language subtitles & Hindi dubs.',
      urlTemplate: 'https://www.youtube.com/results?search_query={title}+full+episode+Muse',
      languages: ['en', 'hi', 'ja', 'ta', 'te', 'zh'],
      builtin: true,
    ),
    SourcePlugin(
      id: 'ani-one-yt',
      name: 'YouTube (Ani-One Asia)',
      type: 'Official Free',
      description: 'Official free simulcasts & anime playlists licensed by Medialink.',
      urlTemplate: 'https://www.youtube.com/results?search_query={title}+Ani-One+Asia',
      languages: ['en', 'hi', 'ta', 'te', 'ja'],
      builtin: true,
    ),
    SourcePlugin(
      id: 'crunchyroll',
      name: 'Crunchyroll',
      type: 'Official Free',
      description: 'Official sub & dub anime streams across 10+ languages.',
      urlTemplate: 'https://www.crunchyroll.com/search?q={title}',
      languages: ['ja', 'en', 'hi', 'ta', 'te', 'es', 'fr', 'de', 'pt', 'ar'],
      builtin: true,
    ),
    SourcePlugin(
      id: 'tubi',
      name: 'Tubi Free Anime',
      type: 'Ad-Supported Free',
      description: 'Free ad-supported classic and popular anime catalog.',
      urlTemplate: 'https://tubitv.com/search/{title}',
      languages: ['en', 'es', 'ja'],
      builtin: true,
    ),
    SourcePlugin(
      id: 'pluto',
      name: 'Pluto TV Anime',
      type: 'Ad-Supported Free',
      description: 'Free live & on-demand anime channels.',
      urlTemplate: 'https://pluto.tv/en/search/details/{title}',
      languages: ['en', 'es', 'ja'],
      builtin: true,
    ),
    SourcePlugin(
      id: 'retrocrush',
      name: 'RetroCrush',
      type: 'Official Free',
      description: 'Free streaming hub for classic anime series and retro movies.',
      urlTemplate: 'https://www.retrocrush.tv/search?q={title}',
      languages: ['en', 'ja'],
      builtin: true,
    ),
  ];

  final SharedPreferences _prefs;
  StorageService(this._prefs);

  String get language => _prefs.getString(_langKey) ?? 'en';
  Future<void> setLanguage(String code) => _prefs.setString(_langKey, code);

  String get subDub => _prefs.getString(_subDubKey) ?? 'sub';
  Future<void> setSubDub(String mode) => _prefs.setString(_subDubKey, mode);

  List<AnimeItem> getWatchlist() {
    final raw = _prefs.getString(_watchlistKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => AnimeItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveWatchlist(List<AnimeItem> list) =>
      _prefs.setString(_watchlistKey, jsonEncode(list.map((e) => e.toJson()).toList()));

  List<DownloadItem> getDownloads() {
    final raw = _prefs.getString(_downloadsKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => DownloadItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveDownloads(List<DownloadItem> list) =>
      _prefs.setString(_downloadsKey, jsonEncode(list.map((e) => e.toJson()).toList()));

  List<SourcePlugin> getPlugins() {
    final raw = _prefs.getString(_pluginsKey);
    if (raw == null) return List.of(defaultPlugins);
    final list = jsonDecode(raw) as List;
    return list.map((e) => SourcePlugin.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> savePlugins(List<SourcePlugin> list) =>
      _prefs.setString(_pluginsKey, jsonEncode(list.map((e) => e.toJson()).toList()));

  Set<int> getWatchedEpisodes(int malId) {
    final list = _prefs.getStringList('$_watchedPrefix$malId') ?? [];
    return list.map(int.parse).toSet();
  }

  Future<void> saveWatchedEpisodes(int malId, Set<int> eps) =>
      _prefs.setStringList('$_watchedPrefix$malId', eps.map((e) => e.toString()).toList());

  List<HistoryEntry> getHistory() {
    final raw = _prefs.getString(_historyKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<HistoryEntry>> recordHistory(AnimeItem anime, int episode) async {
    final current = getHistory()..removeWhere((h) => h.anime.malId == anime.malId);
    final next = [
      HistoryEntry(
        anime: anime,
        lastEpisode: episode,
        updatedAt: DateTime.now().toIso8601String(),
      ),
      ...current,
    ].take(25).toList();
    await _prefs.setString(_historyKey, jsonEncode(next.map((e) => e.toJson()).toList()));
    return next;
  }

  Future<void> clearHistory() => _prefs.remove(_historyKey);

  List<WatchNote> getNotes(int malId) {
    final raw = _prefs.getString('$_notesPrefix$malId');
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => WatchNote.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveNotes(int malId, List<WatchNote> notes) =>
      _prefs.setString('$_notesPrefix$malId', jsonEncode(notes.map((e) => e.toJson()).toList()));

  String exportWatchlistJson(List<AnimeItem> list) =>
      const JsonEncoder.withIndent('  ').convert(list.map((e) => e.toJson()).toList());
}
