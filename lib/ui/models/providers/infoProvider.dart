import 'package:flutter/material.dart';

import 'package:animestream/core/anime/providers/providerDetails.dart';
import 'package:animestream/core/anime/providers/models.dart';
import 'package:animestream/core/anime/providers/titleMatcher.dart';
import 'package:animestream/core/app/logging.dart';
import 'package:animestream/core/app/runtimeDatas.dart';
import 'package:animestream/core/commons/enums.dart';
import 'package:animestream/core/commons/utils.dart';
import 'package:animestream/core/data/animeSpecificPreferenceStore.dart';
import 'package:animestream/core/data/preferences.dart';
import 'package:animestream/core/data/models.dart';
import 'package:animestream/core/data/watching.dart';
import 'package:animestream/core/database/database.dart';
import 'package:animestream/core/database/simkl/simkl.dart';
import 'package:animestream/core/database/handler/handler.dart';
import 'package:animestream/core/database/types.dart';
import 'package:animestream/ui/models/snackBar.dart';
import 'package:animestream/core/anime/providers/sourceManager.dart';

enum InfoView { info, watch }

enum EpisodeFilterMode { all, unwatched, watched, dub, filler }

class InfoProvider extends ChangeNotifier {
  final InfoView initialSection;
  int id;
  InfoProvider(int id, {this.initialSection = InfoView.info}) : this.id = id;

  late DatabaseInfo _data;

  final sourceManager = SourceManager.instance;

  // Will be set in _init()
  late ProviderDetails _selectedSource;

  String? _foundName;
  String? _manualSearchQuery;
  double _matchScore = 0.0;
  bool _isExactMatch = false;
  bool _isConfidentMatch = false;
  String? _matchWarning;
  List<Map<String, String?>> _candidateMatches = [];

  MediaStatus? _mediaListStatus;

  List<EpisodeDetails> _epLinks = [];
  // List<VideoStream> _streamSources = [];
  // List<Map<String, String>> _qualities = [];
  List<List<Map<String, dynamic>>> _visibleEpList = [];
  List<AlternateDatabaseId> _altDatabases = [];

  int _currentPageIndex = 0;
  int _watched = 0;
  int _viewMode = 0;

  // Index of episode selected
  int? _selectedEpisodeToLoadStreams;

  Map? _lastWatchedDurationMap = {};

  bool _started = false;
  bool _epSearcherror = false;
  bool _loggedIn = false;
  bool _dataLoaded = false;
  bool _infoLoadError = false;
  bool _preferDubs = false;
  String _episodeSearchQuery = '';
  EpisodeFilterMode _episodeFilter = EpisodeFilterMode.all;
  bool _episodesDescending = false;

  // Getters
  bool get infoLoadError => _infoLoadError;
  bool get started => _started;
  bool get epSearcherror => _epSearcherror;
  bool get loggedIn => _loggedIn;
  bool get dataLoaded => _dataLoaded;
  bool get preferDubs => _preferDubs;
  String get episodeSearchQuery => _episodeSearchQuery;
  EpisodeFilterMode get episodeFilter => _episodeFilter;
  bool get episodesDescending => _episodesDescending;

  /// Formatted airing countdown (e.g. "Ep 12 airs in 2d 5h") if available
  String? get nextEpisodeCountdown {
    if (!_dataLoaded) return null;
    final next = _data.nextAiringEpisode;
    if (next == null) return null;
    try {
      final dyn = next as dynamic;
      final ep = dyn.episode?.toString() ?? '';
      final sec = int.tryParse(dyn.timeLeft?.toString() ?? '');
      if (ep.isEmpty || sec == null || sec <= 0) return null;
      final d = sec ~/ 86400;
      final h = (sec % 86400) ~/ 3600;
      final m = (sec % 3600) ~/ 60;
      final eta = d > 0 ? '${d}d ${h}h' : (h > 0 ? '${h}h ${m}m' : '${m}m');
      return 'Ep $ep airs in $eta';
    } catch (_) {
      return null;
    }
  }

  set episodeSearchQuery(String val) {
    _episodeSearchQuery = val;
    paginate(_epLinks);
    notifyListeners();
  }

  set episodeFilter(EpisodeFilterMode mode) {
    _episodeFilter = mode;
    paginate(_epLinks);
    notifyListeners();
  }

  void toggleEpisodeSort() {
    _episodesDescending = !_episodesDescending;
    paginate(_epLinks);
    notifyListeners();
  }

  Map? get lastWatchedDurationMap => _lastWatchedDurationMap;

  int get watched => _watched;
  int get viewMode => _viewMode;
  int get currentPageIndex => _currentPageIndex;
  int get viewModeIndexLength => 3;
  int? get selectedEpisodeToLoadStreams => _selectedEpisodeToLoadStreams;

  // List<VideoStream> get streamSources => _streamSources;
  // List<Map<String, String>> get qualities => _qualities;
  List<List<Map<String, dynamic>>> get visibleEpList => _visibleEpList;
  List<AlternateDatabaseId> get altDatabases => _altDatabases;
  List<EpisodeDetails> get epLinks => _epLinks;

  /// Current [MediaStatus] in the user's list
  MediaStatus? get mediaListStatus => _mediaListStatus;

  /// The name found from the search in the source
  String? get foundName => _foundName;

  /// Title match confidence metadata so UI never silently hides a wrong match
  double get matchScore => _matchScore;
  bool get isExactMatch => _isExactMatch;
  bool get isConfidentMatch => _isConfidentMatch;
  String? get matchWarning => _matchWarning;
  List<Map<String, String?>> get candidateMatches => _candidateMatches;

  /// Previously used server in the respective provider
  String? get previouslyUsedServer => _previouslyUsedServer;
  String? get previouslyUsedServerQuality => _previouslyUsedServerQuality;

  /// Currently selected source
  ProviderDetails get selectedSource => _selectedSource;

  /// The Anime info
  DatabaseInfo get data => _data;

  bool _initCalled = false;

  String? aspProvider;
  String? _previouslyUsedServer, _previouslyUsedServerQuality;

  set selectedSource(ProviderDetails val) {
    _selectedSource = val;
    if (aspProvider != val.identifier) {
      aspProvider = val.identifier;
      saveAnimeSpecificPreference(id.toString(), AnimeSpecificPreference(preferredProvider: val.identifier));
    }
    // we just using this condition for validation (too lazy to add a field for it)
    sourceManager.useInbuiltProviders = selectedSource.version == "0.0.0.0";
    notifyListeners();
  }

  // set previouslyUsedServer(String? val) {
  //   if (_previouslyUsedServer == null && _previouslyUsedServer == val) return;
  //   _previouslyUsedServer = val;
  //   saveAnimeSpecificPreference(id.toString(), AnimeSpecificPreference(previouslyUsedServer: val)).then((v) {
  //     notifyListeners();
  //   });
  //   // notifyListeners();
  // }

  set viewMode(int newIndex) {
    _viewMode = newIndex;
    UserPreferences.saveUserPreferences(
      UserPreferencesModel(episodesViewMode: UserPreferencesModel.getViewModeEnum(newIndex)),
    );
    notifyListeners();
  }

  set foundName(String? val) {
    _foundName = val;
    notifyListeners();
  }

  set epSearcherror(bool val) {
    _epSearcherror = val;
    notifyListeners();
  }

  set currentPageIndex(int val) {
    _currentPageIndex = val;
    notifyListeners();
  }

  set selectedEpisodeToLoadStreams(int? newIndex) {
    _selectedEpisodeToLoadStreams = newIndex;
    notifyListeners();
  }

  set preferDubs(bool val) {
    _preferDubs = val;
    UserPreferences.saveUserPreferences(UserPreferencesModel(preferDubs: val));
    paginate(epLinks);
    notifyListeners();
  }

  set manualSearchQuery(String? query) {
    _manualSearchQuery = query;
    notifyListeners();
  }

  /// Called in the init state
  void init() async {
    if (_initCalled) return;
    _initCalled = true;

    // Load manualsearch query and last watch
    final asp = await getAnimeSpecificPreference(id.toString());
    _lastWatchedDurationMap = asp?.lastWatchDuration ?? {};
    _manualSearchQuery = asp?.manualSearchQuery;

    aspProvider = asp?.preferredProvider;

    _previouslyUsedServer = asp?.previouslyUsedServer;

    // Set up sources.
    final sources = sourceManager.sources;
    final matchedSource = sources
        .where((e) => e.identifier == (asp?.preferredProvider ?? currentUserSettings?.preferredProvider))
        .firstOrNull; // pick provider from last selected provider or default one
    selectedSource = matchedSource != null
        ? matchedSource
        : (sources.isEmpty ? sourceManager.inbuiltSources[0] : sources[0]);

    await _getInfo(id);

    if (_disposed) return;

    await loadPreferences();

    // load em concurrently (fixes the delay in loading the progress)
    getWatched();
    getEpisodes();
  }

  /// Fetch preferences
  Future<void> loadPreferences() async {
    final preferences = await UserPreferences.getUserPreferences();
    _viewMode = UserPreferencesModel.getViewModeIndex(preferences.episodesViewMode ?? EpisodeViewModes.tile);
    _preferDubs = preferences.preferDubs ?? false;

    //load TV stuff
    if (await isTv()) {
      // _watchInfoButtonFocusNode.requestFocus();
    }
    notifyListeners();
  }

  Future<void> updatePrevUsedServer(String? server, String? quality) async {
    if (server == null) return;
    _previouslyUsedServer = server;
    _previouslyUsedServerQuality = quality;
    await saveAnimeSpecificPreference(
      id.toString(),
      AnimeSpecificPreference(previouslyUsedServer: server, previouslyUsedServerQuality: quality),
    );
    notifyListeners();
  }

  Future<void> getWatched({bool refreshLastWatchDuration = false}) async {
    try {
      // final isLoggedInAnilist = await AnilistLogin().isLoggedIn();

      final (watched, status) = await getAnimeWatchProgress(id);
      if (_disposed) return;
      
      _watched = watched;
      _started = watched > 0;
      _mediaListStatus = status;
      // } else {
      //   if (_mediaListStatus == null || data.progress == null) {
      //     _watched = 0;
      //     _started = false;
      //   } else {
      //     _watched = data.progress ?? 0;
      //     _started = true;
      //   }
      // }

      final supposedPageIndex = (watched ~/ 25).clamp(0, 999999); //index increases when the episodes are >24

      _currentPageIndex = visibleEpList.isEmpty
          ? 0
          : (supposedPageIndex >= visibleEpList.length ? visibleEpList.length - 1 : supposedPageIndex);

      if (refreshLastWatchDuration) {
        try {
          _lastWatchedDurationMap = (await getAnimeSpecificPreference(id.toString()))?.lastWatchDuration;
        } catch (err) {
          Logs.app.log("failed to update last watch duration");
        }
      }
    } catch (err) {
      Logs.app.log("[WATCH PROGRESS] $err");
      if (currentUserSettings?.showErrors ?? false) {
        floatingSnackBar("Couldn't fetch watch progress: $err", waitForPreviousToFinish: true);
      }
    }

    notifyListeners();
  }

  Future<void> _getInfo(int id) async {
    try {
      _loggedIn = await DatabaseHandler().isLoggedIn();

      // Fetch anime details directly without waiting on auxiliary trackers
      final info = await DatabaseHandler().getAnimeInfo(id);
      if (_disposed) return;
      final s = _altDatabases.toSet();
      s.addAll(info.alternateDatabases);
      _altDatabases = s.toList();
      _dataLoaded = true;
      _data = info;

      // cache fuck this up :)
      // _mediaListStatus = assignItemEnum(data.mediaListStatus);
      notifyListeners();

      // Resolve Simkl ID asynchronously
      final anilistId = currentUserSettings?.database == Databases.anilist
          ? id
          : _altDatabases.where((d) => d.database == Databases.anilist).firstOrNull?.id;
      final malId = currentUserSettings?.database == Databases.mal
          ? id
          : _altDatabases.where((d) => d.database == Databases.mal).firstOrNull?.id;
      _resolveSimklId(anilistId: anilistId, malId: malId);
    } catch (err) {
      Logs.app.log(err.toString());
      if (currentUserSettings?.showErrors ?? false) floatingSnackBar(err.toString());
      _infoLoadError = true;
      notifyListeners();
    }
  }

  void _resolveSimklId({int? anilistId, int? malId}) async {
    try {
      if (_altDatabases.any((db) => db.database == Databases.simkl)) return;

      final simklId = await Simkl().getIdFromRedirect(anilistId: anilistId, malId: malId);
      if (_disposed) return;
      if (simklId != null) {
        final s = _altDatabases.toSet();
        s.add(AlternateDatabaseId(database: Databases.simkl, id: simklId));
        _altDatabases = s.toList();
        notifyListeners();
      }
    } catch (err) {
      Logs.app.log("[INFO] couldn't resolve simkl id: $err");
    }
  }

  /// Builds a lookup of episode number -> {title, thumbnail} from AniList streamingEpisodes
  Map<int, ({String? title, String? thumbnail})> _buildEpisodeMetaLookup() {
    final map = <int, ({String? title, String? thumbnail})>{};
    if (!_dataLoaded) return map;
    final list = _data.streamingEpisodes;
    for (int i = 0; i < list.length; i++) {
      final rawTitle = list[i]['title']?.trim() ?? '';
      final rawThumb = list[i]['thumbnail']?.trim();
      final epMatch = RegExp(r'(?:episode|ep\.?)\s*(\d+)\s*[-:–—]?\s*(.*)', caseSensitive: false).firstMatch(rawTitle);
      final epNum = epMatch != null ? int.tryParse(epMatch.group(1) ?? '') : (i + 1);
      final cleanTitle = epMatch != null ? (epMatch.group(2)?.trim() ?? '') : rawTitle;
      if (epNum != null && epNum > 0) {
        map[epNum] = (
          title: cleanTitle.isNotEmpty ? cleanTitle : (rawTitle.isNotEmpty ? rawTitle : null),
          thumbnail: (rawThumb != null && rawThumb.isNotEmpty) ? rawThumb : null,
        );
      }
    }
    return map;
  }

  // cleaned, refactored and pretty good ig
  void paginate(List<EpisodeDetails> links) {
    final metaLookup = _buildEpisodeMetaLookup();
    final enriched = links.map((ep) {
      final meta = metaLookup[ep.episodeNumber];
      final hasTitle = ep.episodeTitle != null && ep.episodeTitle!.trim().isNotEmpty;
      final hasThumb = ep.thumbnail != null && ep.thumbnail!.trim().isNotEmpty;
      if ((hasTitle && hasThumb) || meta == null) return ep;
      return EpisodeDetails(
        episodeLink: ep.episodeLink,
        episodeNumber: ep.episodeNumber,
        episodeTitle: hasTitle ? ep.episodeTitle : meta.title,
        thumbnail: hasThumb ? ep.thumbnail : meta.thumbnail,
        hasDub: ep.hasDub,
        isFiller: ep.isFiller,
        metadata: ep.metadata,
        description: ep.description,
      );
    }).toList();

    _epLinks = enriched;
    _visibleEpList.clear();

    final filteredList = <Map<String, dynamic>>[];
    int? watchedProgressIndex; // js a variable to track the last watched episode in filtered list

    // filter the list based on preferDubs, episodeFilter, and episodeSearchQuery
    final q = _episodeSearchQuery.trim().toLowerCase();
    for (int i = 0; i < _epLinks.length; i++) {
      final ep = enriched[i];
      final hasDub = ep.hasDub ?? false;
      final isFiller = ep.isFiller ?? false;
      final isWatched = ep.episodeNumber <= watched;

      if (_preferDubs && !hasDub) continue;
      if (_episodeFilter == EpisodeFilterMode.unwatched && isWatched) continue;
      if (_episodeFilter == EpisodeFilterMode.watched && !isWatched) continue;
      if (_episodeFilter == EpisodeFilterMode.dub && !hasDub) continue;
      if (_episodeFilter == EpisodeFilterMode.filler && !isFiller) continue;
      if (q.isNotEmpty) {
        final numStr = ep.episodeNumber.toString();
        final titleStr = (ep.episodeTitle ?? '').toLowerCase();
        if (!numStr.contains(q) && !titleStr.contains(q)) continue;
      }

      if (watched == i) watchedProgressIndex = filteredList.length;
      filteredList.add({'realIndex': i, 'epLink': ep});
    }

    if (_episodesDescending) {
      filteredList.setAll(0, filteredList.reversed.toList());
    }

    // Paginate to sections of 24 stuff
    for (int i = 0; i < filteredList.length; i += 24) {
      int end = (i + 24 < filteredList.length) ? i + 24 : filteredList.length;
      _visibleEpList.add(filteredList.sublist(i, end));
    }

    if (_visibleEpList.isEmpty) {
      // to avoid errors ofcourse
      _visibleEpList.add([]);
      _currentPageIndex = 0;
    } else {
      _currentPageIndex = watchedProgressIndex != null ? (watchedProgressIndex ~/ 24) : 0;
    }

    // _currentPageIndex = _currentPageIndex >= _visibleEpList.length ? _visibleEpList.length-1 : _currentPageIndex;
  }

  Future<bool> _search(String query, {bool allowLowConfidence = false}) async {
    final sr = await sourceManager.searchInSource(selectedSource.identifier, query);
    if (sr.isEmpty) {
      _foundName = null;
      _matchScore = 0.0;
      _isExactMatch = false;
      _isConfidentMatch = false;
      _candidateMatches = [];
      notifyListeners();
      throw Exception("Search results were empty!");
    }

    final targetTitles = <String>[
      if (_manualSearchQuery != null && _manualSearchQuery!.trim().isNotEmpty) _manualSearchQuery!,
      if (data.title['english'] != null) data.title['english']!,
      if (data.title['romaji'] != null) data.title['romaji']!,
      if (data.title['native'] != null) data.title['native']!,
    ];

    final ranked = TitleMatcher.rankResults(sr, targetTitles);
    if (ranked.isEmpty) {
      throw Exception("No comparable search results!");
    }

    final best = ranked.first;
    _matchScore = best.score;
    _isExactMatch = best.isExact;
    _isConfidentMatch = best.isConfident;
    _candidateMatches = ranked.take(6).map((r) => r.item).toList();

    // NEVER silently auto-load episodes for a wrong show (e.g. "Dragon Ball Super"
    // when the user clicked "Dragon Ball Super: Beerus")!
    if (!best.isConfident && !allowLowConfidence) {
      _foundName = null;
      _epLinks = [];
      _visibleEpList = [[]];
      _currentPageIndex = 0;
      _matchWarning =
          'No exact match found on ${selectedSource.name}. Pick the right show below or switch source.';
      _epSearcherror = true;
      notifyListeners();
      return false;
    }

    final alias = best.item['alias'];
    if (alias == null || alias.isEmpty) {
      throw Exception("Matched item had an empty alias!");
    }

    _matchWarning = null;
    final links = await sourceManager.getAnimeEpisodes(selectedSource.identifier, alias);
    paginate(links);
    _foundName = best.item['name'];
    _epSearcherror = false;
    notifyListeners();
    return true;
  }

  /// Directly loads episodes for a user-selected candidate match from the warning list.
  Future<void> selectCandidate(Map<String, String?> item) async {
    final alias = item['alias'];
    if (alias == null || alias.isEmpty) return;
    _epSearcherror = false;
    _matchWarning = null;
    _foundName = null;
    notifyListeners();
    try {
      final links = await sourceManager.getAnimeEpisodes(selectedSource.identifier, alias);
      paginate(links);
      _foundName = item['name'];
      _isConfidentMatch = true;
      _matchScore = 1.0;
      _manualSearchQuery = item['name'];
      await saveAnimeSpecificPreference(
        id.toString(),
        AnimeSpecificPreference(manualSearchQuery: item['name']),
      );
      notifyListeners();
    } catch (err) {
      Logs.app.log("[SELECT CANDIDATE] $err");
      _epSearcherror = true;
      _matchWarning = 'Failed to load episodes for ${item['name'] ?? 'selected title'}.';
      notifyListeners();
    }
  }

  Future<void> getEpisodes() async {
    _foundName = null;
    _epSearcherror = false;
    _matchWarning = null;
    _candidateMatches = [];
    try {
      String searchTitle = data.title['english'] ?? data.title['romaji'] ?? '';
      if (_manualSearchQuery != null) {
        searchTitle = _manualSearchQuery!;
      }
      final ok = await _search(searchTitle, allowLowConfidence: _manualSearchQuery != null);
      if (ok) return;

      // Try romaji title if different and not manually overridden
      final romajiTitle = data.title['romaji'];
      if (_manualSearchQuery == null && romajiTitle != null && romajiTitle != searchTitle) {
        try {
          final romajiOk = await _search(romajiTitle);
          if (romajiOk) return;
        } catch (e) {
          Logs.app.log(e.toString());
        }
      }
    } catch (err) {
      Logs.app.log(err.toString());

      // try again with romaji title if english title failed
      final hasEnglishTitle = data.title['english'] != null;
      final didUseManualQuery = _manualSearchQuery != null;

      final romajiTitle = data.title['romaji'];
      if (hasEnglishTitle && !didUseManualQuery && romajiTitle != null && romajiTitle != data.title['english']) {
        try {
          await _search(romajiTitle);
          return;
        } catch (e) {
          Logs.app.log(e.toString());
        }
      }

      _epSearcherror = true;
      notifyListeners();
      if (currentUserSettings?.showErrors ?? false) {
        floatingSnackBar(err.toString());
      }
    }
  }

  void clearLastWatchDuration() async {
    _lastWatchedDurationMap = {};
    await saveAnimeSpecificPreference(
      id.toString(),
      AnimeSpecificPreference(lastWatchDuration: _lastWatchedDurationMap),
    );
    notifyListeners();
  }

  static IconData getTrackerIcon(MediaStatus? mediaListStatus) {
    switch (mediaListStatus?.name) {
      case "CURRENT":
        return Icons.movie_outlined;
      case "PLANNING":
        return Icons.calendar_month_outlined;
      case "COMPLETED":
        return Icons.done_all_rounded;
      case "DROPPED":
        return Icons.close_rounded;
      case "PAUSED":
        return Icons.pause_circle_outline_rounded;
      default:
        return Icons.add_rounded;
    }
  }

  void refreshListStatus(String? status, int progress) {
    _mediaListStatus = assignItemEnum(status);
    _watched = progress;
    _started = progress > 0;

    // recalculate the page index based on updated value
    paginate(epLinks);
    notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }
}
