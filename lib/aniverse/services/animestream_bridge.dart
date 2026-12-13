import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:animestream/core/anime/providers/models.dart';
import 'package:animestream/core/anime/providers/titleMatcher.dart';
import 'package:animestream/core/app/runtimeDatas.dart';
import 'package:animestream/core/commons/enums.dart';
import 'package:animestream/core/database/database.dart';
import 'package:animestream/core/database/anilist/anilist.dart';
import 'package:animestream/core/database/handler/handler.dart';
import 'package:animestream/core/downloader/downloadManager.dart';
import 'package:animestream/ui/models/playerControllers/betterPlayer.dart';
import 'package:animestream/ui/models/playerControllers/fvp_mdk.dart';
import 'package:animestream/ui/models/providers/infoProvider.dart';
import 'package:animestream/ui/models/providers/playerDataProvider.dart';
import 'package:animestream/ui/models/providers/playerProvider.dart';
import 'package:animestream/ui/models/snackBar.dart';
import 'package:animestream/ui/pages/downloads.dart';
import 'package:animestream/ui/pages/info.dart';
import 'package:animestream/ui/pages/lists.dart';
import 'package:animestream/ui/pages/search.dart';
import 'package:animestream/ui/pages/settings.dart';
import 'package:animestream/ui/pages/watch.dart';

import '../models/models.dart';

/// Connects the custom AniVerse UI directly to Animestream's real backend:
/// scrapers/providers, video player (BetterPlayer / FVP), PiP, DownloadManager,
/// and AniList / MAL / Simkl tracking.
class AnimestreamBridge {
  AnimestreamBridge._();

  /// Opens Animestream's real Info/Watch/Download page for an anime.
  static Future<void> openAnimeInfo(
    BuildContext context,
    int animeId, {
    bool openToWatch = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Info(
          id: animeId,
          initialSection: openToWatch ? InfoView.watch : InfoView.info,
        ),
      ),
    );
  }

  /// Opens an AnimeItem using the right backend path:
  /// - Regular AniList/MAL anime -> Animestream's real Info page (all scrapers, player, downloads, sync).
  /// - If `anilistId` is missing and active DB is AniList, resolves via AniList search + TitleMatcher
  ///   instead of blindly passing a MAL ID (which opens the wrong anime).
  /// - Open-license or Internet Archive direct MP4 -> handled via callback to WatchRoom.
  static Future<void> openAnime(
    BuildContext context,
    AnimeItem anime, {
    required ValueChanged<AnimeItem> onOpenDirectStream,
    bool openToWatch = false,
  }) async {
    if (anime.isOpenLicense || anime.isArchive) {
      onOpenDirectStream(anime);
      return;
    }

    int? id = anime.anilistId;
    final activeDb = currentUserSettings?.database ?? Databases.anilist;

    if (id == null && activeDb == Databases.anilist && anime.title.trim().isNotEmpty) {
      try {
        final results = await Anilist().search(anime.title);
        final candidates = results
            .map((r) => {
                  'name': r.title['english'] ?? r.title['romaji'] ?? '',
                  'alias': r.id.toString(),
                })
            .toList();
        final ranked = TitleMatcher.rankResults(candidates, [anime.title]);
        if (ranked.isNotEmpty && ranked.first.isConfident) {
          id = int.tryParse(ranked.first.item['alias'] ?? '');
        }
      } catch (_) {}
    }

    id ??= activeDb == Databases.mal ? anime.malId : null;

    if (id != null && id > 0 && context.mounted) {
      await openAnimeInfo(context, id, openToWatch: openToWatch);
    } else if (context.mounted) {
      onOpenDirectStream(anime);
    }
  }

  /// Plays any direct HTTP/MP4/M3U8 or local video file inside Animestream's
  /// native video player (BetterPlayer on Android with PiP, FVP on desktop).
  static Future<void> playDirectStream(
    BuildContext context, {
    required String url,
    required String title,
    int episode = 1,
    bool isLocal = false,
    String? subtitleUrl,
  }) async {
    if (url.trim().isEmpty) {
      floatingSnackBar('No playable URL provided.');
      return;
    }
    final controller = Platform.isAndroid ? BetterPlayerWrapper() : FvpWrapper();
    final subFormat = subtitleUrl?.split('.').lastOrNull ?? 'vtt';

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => PlayerDataProvider(
                initialStreams: [],
                initialStream: VideoStream(
                  quality: 'default',
                  url: url,
                  server: isLocal ? 'local' : 'direct',
                  backup: false,
                  subtitle: subtitleUrl,
                  subtitleFormat: subFormat,
                ),
                epLinks: const [],
                showTitle: title,
                showId: 0,
                selectedSource: 'default',
                startIndex: (episode - 1).clamp(0, 9999),
                altDatabases: const [],
                preferDubs: false,
                lastWatchDuration: null,
              ),
            ),
            ChangeNotifierProvider(
              create: (_) => PlayerProvider(controller, isLocal),
            ),
          ],
          child: Watch(
            controller: controller,
            localSource: isLocal,
          ),
        ),
      ),
    );
  }

  /// Enqueues a real download task in Animestream's DownloadManager.
  static Future<bool> enqueueDownload(String url, String filename) async {
    final safeName = filename.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    final ok = await DownloadManager().addDownloadTask(
      url,
      safeName.isEmpty ? 'episode' : safeName,
    );
    if (ok) {
      floatingSnackBar('Download queued: $safeName');
    }
    return ok;
  }

  /// Fetches the user's synced anime list from Animestream's active tracker
  /// (AniList, MAL, Simkl, or LocalTracker).
  static Future<List<AnimeItem>> fetchSyncedWatchlist() async {
    try {
      final userName = storedUserData?.name ?? 'User';
      final lists = await DatabaseHandler().getUserAnimeList(userName);
      final result = <AnimeItem>[];
      for (final list in lists) {
        final category = _mapListCategory(list.name, list.status);
        for (final item in list.list) {
          final title = item.title['english'] ?? item.title['romaji'] ?? 'Untitled';
          result.add(
            AnimeItem(
              malId: item.id,
              anilistId: item.id,
              title: title,
              titleJapanese: item.title['native'] ?? '',
              episodes: item.episodes,
              score: item.rating,
              imageUrl: item.coverImage,
              listCategory: category,
            ),
          );
        }
      }
      return result;
    } catch (_) {
      return const [];
    }
  }

  static String _mapListCategory(String name, String status) {
    final lower = name.toLowerCase();
    final st = status.toUpperCase();
    if (st == 'CURRENT' || lower.contains('watch')) return 'watching';
    if (st == 'PLANNING' || lower.contains('plan')) return 'plan';
    if (st == 'COMPLETED' || lower.contains('complet')) return 'completed';
    if (st == 'PAUSED' || lower.contains('pause') || lower.contains('hold')) return 'on_hold';
    if (st == 'DROPPED' || lower.contains('drop')) return 'dropped';
    return 'watching';
  }

  static Future<void> openSettings(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsPage()),
    );
  }

  static Future<void> openNativeDownloads(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DownloadsPage()),
    );
  }

  static Future<void> openNativeLists(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AnimeLists()),
    );
  }

  static Future<void> openNativeSearch(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const Search()),
    );
  }
}
