import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animestream/core/app/update.dart';
import 'package:animestream/core/commons/utils.dart';
import 'package:animestream/core/data/downloadHistory.dart';
import 'package:animestream/ui/models/providers/mainNavProvider.dart';
import 'package:animestream/ui/models/snackBar.dart';

import 'models/models.dart';
import 'services/animestream_bridge.dart';
import 'services/i18n.dart';
import 'services/storage_service.dart';
import 'screens/home_screen.dart';
import 'screens/watch_room_screen.dart';
import 'screens/manga_screen.dart';
import 'screens/archive_screen.dart';
import 'screens/browse_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/watchlist_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/plugins_screen.dart';

/// Custom AniVerse shell placed directly on top of Animestream's backend.
/// Keeps all Animestream providers, DownloadManager, BetterPlayer/FVP, PiP,
/// and AniList/MAL/Simkl sync intact.
class AniverseShell extends StatefulWidget {
  final SharedPreferences prefs;
  const AniverseShell({super.key, required this.prefs});

  @override
  State<AniverseShell> createState() => _AniverseShellState();
}

class _AniverseShellState extends State<AniverseShell> {
  late final StorageService _storage;
  int _selectedIndex = 0;
  AnimeItem? _activeAnime;
  String? _selectedGenre;
  bool _popInvoked = false;

  late String _lang;
  late String _subDub;
  late List<AnimeItem> _watchlist;
  late List<HistoryEntry> _history;
  late List<DownloadItem> _downloads;
  late List<SourcePlugin> _plugins;

  @override
  void initState() {
    super.initState();
    _storage = StorageService(widget.prefs);
    _lang = _storage.language;
    _subDub = _storage.subDub;
    _watchlist = _storage.getWatchlist();
    _history = _storage.getHistory();
    _downloads = _storage.getDownloads();
    _plugins = _storage.getPlugins();

    // Initialize Animestream's backend (DownloadHistory, update check, AniList/MAL/Simkl lists)
    final provider = context.read<MainNavProvider>();
    isTv().then((value) => provider.tv = value);
    DownloadHistory.initBox();
    checkForUpdates().then((data) {
      if (data != null && mounted) {
        showUpdateSheet(context, data);
      }
    });
    provider.init();

    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowDisclaimer());
  }

  Future<void> _maybeShowDisclaimer() async {
    const key = 'av_disclaimer_accepted_v1';
    if (widget.prefs.getBool(key) == true || !mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.amber),
            SizedBox(width: 8),
            Text('Disclaimer'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Text(
            'AniVerse does not host, upload, store, or distribute any video, audio, or manga files on its own servers.\n\n'
            'All metadata comes from third-party APIs (AniList, MyAnimeList, Simkl), and any streams, external links, or plugins '
            'are provided by independent third-party sources not affiliated with or controlled by AniVerse.\n\n'
            'You are solely responsible for ensuring that your use of this app and any content you access complies with all '
            'applicable copyright laws in your country. The developers assume no liability for any unauthorized or copyrighted content.',
            style: TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              widget.prefs.setBool(key, true);
              Navigator.of(ctx).pop();
            },
            child: const Text('I Understand'),
          ),
        ],
      ),
    );
  }

  void _openAnime(AnimeItem anime, {bool openToWatch = false}) {
    AnimestreamBridge.openAnime(
      context,
      anime,
      openToWatch: openToWatch,
      onOpenDirectStream: (direct) {
        setState(() {
          _activeAnime = direct;
          _selectedIndex = 1;
        });
      },
    );
  }

  void _toggleWatchlist(AnimeItem anime) {
    setState(() {
      final exists = _watchlist.any((a) => a.malId == anime.malId);
      if (exists) {
        _watchlist.removeWhere((a) => a.malId == anime.malId);
      } else {
        _watchlist.insert(0, anime);
      }
    });
    _storage.saveWatchlist(_watchlist);
  }

  void _changeCategory(AnimeItem anime, String category) {
    setState(() {
      _watchlist = _watchlist
          .map((a) => a.malId == anime.malId ? a.copyWith(listCategory: category) : a)
          .toList();
    });
    _storage.saveWatchlist(_watchlist);
  }

  Future<void> _recordHistory(AnimeItem anime, int episode) async {
    final next = await _storage.recordHistory(anime, episode);
    if (mounted) setState(() => _history = next);
  }

  void _addDownload(DownloadItem item) {
    setState(() => _downloads.insert(0, item));
    _storage.saveDownloads(_downloads);
  }

  void _removeDownload(String id) {
    setState(() => _downloads.removeWhere((d) => d.id == id));
    _storage.saveDownloads(_downloads);
  }

  void _updatePlugins(List<SourcePlugin> next) {
    setState(() => _plugins = next);
    _storage.savePlugins(next);
  }

  Future<void> _popTimeoutWindow() async {
    await Future.delayed(const Duration(seconds: 3));
    _popInvoked = false;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;
    final isExtended = width >= 1200;

    final pages = [
      HomeScreen(
        langCode: _lang,
        history: _history,
        onOpenAnime: _openAnime,
        onToggleWatchlist: _toggleWatchlist,
        onClearHistory: () async {
          await _storage.clearHistory();
          if (mounted) setState(() => _history = []);
        },
        watchlist: _watchlist,
        onJumpBrowse: () => setState(() => _selectedIndex = 4),
        onSelectGenre: (g) => setState(() {
          _selectedGenre = g;
          _selectedIndex = 4;
        }),
      ),
      WatchRoomScreen(
        anime: _activeAnime,
        storage: _storage,
        plugins: _plugins,
        langCode: _lang,
        subDub: _subDub,
        isInWatchlist: _activeAnime != null && _watchlist.any((a) => a.malId == _activeAnime!.malId),
        onToggleWatchlist: _toggleWatchlist,
        onAddDownload: _addDownload,
        onChangeLang: (code) {
          setState(() => _lang = code);
          _storage.setLanguage(code);
        },
        onChangeSubDub: (mode) {
          setState(() => _subDub = mode);
          _storage.setSubDub(mode);
        },
        onRecordHistory: _recordHistory,
      ),
      const MangaScreen(),
      ArchiveScreen(onOpenAnime: _openAnime),
      BrowseScreen(onOpenAnime: _openAnime, initialGenre: _selectedGenre),
      ScheduleScreen(onOpenAnime: _openAnime),
      WatchlistScreen(
        watchlist: _watchlist,
        onOpenAnime: (a) => _openAnime(a, openToWatch: true),
        onRemove: _toggleWatchlist,
        onChangeCategory: _changeCategory,
        onExportJson: () => _storage.exportWatchlistJson(_watchlist),
      ),
      DownloadsScreen(
        downloads: _downloads,
        onAdd: _addDownload,
        onRemove: _removeDownload,
      ),
      PluginsScreen(
        plugins: _plugins,
        onChanged: _updatePlugins,
      ),
    ];

    final navItems = <({IconData icon, String label})>[
      (icon: Icons.home_rounded, label: AppStrings.t(_lang, 'home')),
      (icon: Icons.live_tv_rounded, label: AppStrings.t(_lang, 'watch')),
      (icon: Icons.menu_book_rounded, label: AppStrings.t(_lang, 'manga')),
      (icon: Icons.video_library_rounded, label: AppStrings.t(_lang, 'archive')),
      (icon: Icons.grid_view_rounded, label: AppStrings.t(_lang, 'browse')),
      (icon: Icons.calendar_today_rounded, label: AppStrings.t(_lang, 'schedule')),
      (icon: Icons.bookmark_rounded, label: AppStrings.t(_lang, 'watchlist')),
      (icon: Icons.download_rounded, label: AppStrings.t(_lang, 'downloads')),
      (icon: Icons.extension_rounded, label: AppStrings.t(_lang, 'plugins')),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
          return;
        }
        if (_popInvoked) return await SystemNavigator.pop();
        floatingSnackBar('Hit back once again to exit the app');
        _popInvoked = true;
        _popTimeoutWindow();
      },
      child: Theme(
        data: Theme.of(context).copyWith(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.bg,
          colorScheme: const ColorScheme.dark(
            primary: AppColors.primary,
            secondary: AppColors.pink,
            tertiary: AppColors.cyan,
            surface: AppColors.surface,
          ),
          cardTheme: CardThemeData(
            color: AppColors.card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        child: Scaffold(
          backgroundColor: AppColors.bg,
          drawer: isWide
              ? null
              : Drawer(
                  backgroundColor: AppColors.surface,
                  child: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset('lib/assets/icons/logo.png', width: 38, height: 38, fit: BoxFit.cover),
                              ),
                              const SizedBox(width: 10),
                              const Text('AniVerse', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        for (int i = 0; i < navItems.length; i++)
                          ListTile(
                            leading: Icon(
                              navItems[i].icon,
                              color: _selectedIndex == i ? AppColors.primary : AppColors.textMuted,
                            ),
                            title: Text(
                              navItems[i].label,
                              style: TextStyle(
                                fontWeight: _selectedIndex == i ? FontWeight.w700 : FontWeight.w500,
                                color: _selectedIndex == i ? Colors.white : AppColors.textMuted,
                              ),
                            ),
                            selected: _selectedIndex == i,
                            selectedTileColor: AppColors.primary.withValues(alpha: 0.16),
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _selectedIndex = i);
                            },
                          ),
                        const Divider(color: Color(0x1FFFFFFF)),
                        ListTile(
                          leading: const Icon(Icons.settings_rounded, color: AppColors.cyan),
                          title: const Text('Settings & Sync'),
                          onTap: () {
                            Navigator.pop(context);
                            AnimestreamBridge.openSettings(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
          body: SafeArea(
            child: isWide
                ? Row(
                    children: [
                      NavigationRail(
                        backgroundColor: AppColors.surface,
                        extended: isExtended,
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset('lib/assets/icons/logo.png', width: 38, height: 38, fit: BoxFit.cover),
                              ),
                              if (isExtended) ...[
                                const SizedBox(width: 10),
                                const Text('AniVerse', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                              ],
                            ],
                          ),
                        ),
                        destinations: [
                          for (final item in navItems)
                            NavigationRailDestination(
                              icon: Icon(item.icon),
                              label: Text(item.label),
                            ),
                        ],
                      ),
                      const VerticalDivider(width: 1, thickness: 1, color: Color(0x14FFFFFF)),
                      Expanded(child: pages[_selectedIndex]),
                    ],
                  )
                : pages[_selectedIndex],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  backgroundColor: AppColors.surface,
                  selectedIndex: const [0, 4, 6, 7, 2].indexOf(_selectedIndex).clamp(0, 4),
                  onDestinationSelected: (i) {
                    const map = [0, 4, 6, 7, 2];
                    setState(() => _selectedIndex = map[i]);
                  },
                  destinations: [
                    NavigationDestination(icon: const Icon(Icons.home_rounded), label: AppStrings.t(_lang, 'home')),
                    NavigationDestination(icon: const Icon(Icons.grid_view_rounded), label: AppStrings.t(_lang, 'browse')),
                    NavigationDestination(icon: const Icon(Icons.bookmark_rounded), label: AppStrings.t(_lang, 'watchlist')),
                    NavigationDestination(icon: const Icon(Icons.download_rounded), label: AppStrings.t(_lang, 'downloads')),
                    NavigationDestination(icon: const Icon(Icons.menu_book_rounded), label: AppStrings.t(_lang, 'manga')),
                  ],
                ),
        ),
      ),
    );
  }
}
