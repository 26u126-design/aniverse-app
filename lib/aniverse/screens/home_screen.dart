import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animestream/core/app/runtimeDatas.dart';
import 'package:animestream/ui/models/providers/mainNavProvider.dart';
import '../models/models.dart';
import '../services/anilist_service.dart';
import '../services/animestream_bridge.dart';
import '../services/i18n.dart';
import '../theme/aniverse_theme.dart';

class HomeScreen extends StatefulWidget {
  final String langCode;
  final List<HistoryEntry> history;
  final ValueChanged<AnimeItem> onOpenAnime;
  final ValueChanged<AnimeItem> onToggleWatchlist;
  final VoidCallback onClearHistory;
  final List<AnimeItem> watchlist;
  final VoidCallback onJumpBrowse;
  final ValueChanged<String>? onSelectGenre;

  const HomeScreen({
    super.key,
    required this.langCode,
    required this.history,
    required this.onOpenAnime,
    required this.onToggleWatchlist,
    required this.onClearHistory,
    required this.watchlist,
    required this.onJumpBrowse,
    this.onSelectGenre,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<AnimeItem> _trending = [];
  List<AnimeItem> _popular = [];
  bool _loading = true;
  int _heroIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      AniListService.fetchTrendingAnime(),
      AniListService.fetchPopularAnime(),
    ]);
    if (!mounted) return;
    setState(() {
      _trending = results[0];
      _popular = results[1];
      _loading = false;
    });
  }

  Widget _buildPosterCard(AnimeItem anime, {double width = 148, double height = 228}) {
    return SizedBox(
      width: width,
      height: height,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => widget.onOpenAnime(anime),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                anime.imageUrl.isNotEmpty
                    ? Image.network(
                        anime.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholderCover(anime),
                      )
                    : _placeholderCover(anime),
                // Bottom cinematic gradient overlay
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.42, 1.0],
                      colors: [Colors.transparent, Color(0xEE07070E)],
                    ),
                  ),
                ),
                // Top-left type / Free HD badge
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: anime.isOpenLicense
                          ? AppColors.success.withValues(alpha: 0.9)
                          : Colors.black.withValues(alpha: 0.65),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                    ),
                    child: Text(
                      anime.isOpenLicense ? 'FREE HD' : anime.type,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
                // Top-right rating pill
                if (anime.score != null && anime.score! > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.black.withValues(alpha: 0.68),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                          const SizedBox(width: 2),
                          Text(
                            anime.score!.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Bottom title & year/episodes
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        anime.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          height: 1.2,
                          color: Colors.white,
                        ),
                      ),
                      if (anime.episodes != null || anime.year.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          [
                            if (anime.year.isNotEmpty) anime.year,
                            if (anime.episodes != null) '${anime.episodes} ep',
                          ].join(' · '),
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeholderCover(AnimeItem anime) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4C1D95), Color(0xFF0E7490)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_circle_fill_rounded, size: 42, color: Colors.white70),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                anime.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carouselSection(String title, IconData icon, Color accent, List<AnimeItem> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              TextButton(
                onPressed: widget.onJumpBrowse,
                child: const Text('See all', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 234,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _buildPosterCard(items[i]),
          ),
        ),
        const SizedBox(height: 26),
      ],
    );
  }

  Widget _buildHero(List<AnimeItem> heroList) {
    final spotlight = heroList[_heroIndex.clamp(0, heroList.length - 1)];
    final inList = widget.watchlist.any((a) => a.malId == spotlight.malId);
    final bgUrl = spotlight.bannerUrl.isNotEmpty ? spotlight.bannerUrl : spotlight.imageUrl;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        height: 310,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.22),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bgUrl.isNotEmpty)
              Image.network(
                bgUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholderCover(spotlight),
              )
            else
              _placeholderCover(spotlight),
            // Rich layered scrim
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.45, 1.0],
                  colors: [Color(0x5508080F), Color(0x9908080F), Color(0xF508080F)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: const LinearGradient(colors: [AppColors.primary, AppColors.pink]),
                        ),
                        child: const Text(
                          'SPOTLIGHT',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.8),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (spotlight.score != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.black.withValues(alpha: 0.55),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, size: 13, color: Colors.amber),
                              const SizedBox(width: 3),
                              Text(
                                spotlight.score!.toStringAsFixed(1),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(width: 8),
                      if (spotlight.year.isNotEmpty)
                        Text(spotlight.year, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    spotlight.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    spotlight.synopsis,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Colors.white70, height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: const LinearGradient(colors: [AppColors.primary, AppColors.pink]),
                          ),
                          child: ElevatedButton.icon(
                            onPressed: () => widget.onOpenAnime(spotlight),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 22),
                            label: const Text('Watch Now', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        tooltip: inList ? 'Remove from Watchlist' : 'Add to Watchlist',
                        onPressed: () => widget.onToggleWatchlist(spotlight),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: Icon(inList ? Icons.bookmark_added_rounded : Icons.bookmark_add_outlined),
                      ),
                    ],
                  ),
                  if (heroList.length > 1) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        heroList.length.clamp(0, 5),
                        (i) => GestureDetector(
                          onTap: () => setState(() => _heroIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: 5,
                            width: _heroIndex == i ? 22 : 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: _heroIndex == i ? AppColors.cyan : Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainNav = context.watch<MainNavProvider>();
    final heroList = _trending.isNotEmpty ? _trending.take(5).toList() : AniListService.fallbackAnime;

    final backendHistory = mainNav.recentlyWatched.items.map((item) {
      final title = item.title['english'] ?? item.title['romaji'] ?? 'Untitled';
      return HistoryEntry(
        anime: AnimeItem(
          malId: item.id,
          anilistId: item.id,
          title: title,
          episodes: item.totalEpisodes,
          score: item.rating,
          imageUrl: item.coverImage,
        ),
        lastEpisode: item.watchedEpisodeCount ?? 1,
        updatedAt: '',
      );
    }).toList();
    final combinedHistory = backendHistory.isNotEmpty ? backendHistory : widget.history;

    final airingThisSeason = mainNav.currentlyAiring.items.map((item) {
      final title = item.title['english'] ?? item.title['romaji'] ?? 'Untitled';
      return AnimeItem(
        malId: item.id,
        anilistId: item.id,
        title: title,
        episodes: item.totalEpisodes,
        score: item.rating,
        imageUrl: item.coverImage,
        type: 'TV',
      );
    }).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        await Future.wait([
          _load(),
          mainNav.refresh(refreshPage: 0, fromSettings: false),
        ]);
      },
      child: ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 28),
        children: [
          // Modern Top Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                if (MediaQuery.of(context).size.width < 900)
                  IconButton(
                    icon: const Icon(Icons.menu_rounded),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('lib/assets/icons/logo.png', width: 32, height: 32, fit: BoxFit.cover),
                ),
                const SizedBox(width: 10),
                const Text(
                  'AniVerse',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                ),
                const Spacer(),
                IconButton.filledTonal(
                  tooltip: 'Surprise Me (Random Anime)',
                  style: IconButton.styleFrom(backgroundColor: AniVerseTheme.surface),
                  icon: const Icon(Icons.casino_rounded, size: 20, color: AniVerseTheme.pink),
                  onPressed: () {
                    final pool = [..._trending, ..._popular];
                    if (pool.isEmpty) return;
                    final pick = pool[Random().nextInt(pool.length)];
                    widget.onOpenAnime(pick);
                  },
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Search Anime',
                  style: IconButton.styleFrom(backgroundColor: AniVerseTheme.surface),
                  icon: const Icon(Icons.search_rounded, size: 20),
                  onPressed: () => AnimestreamBridge.openNativeSearch(context),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => AnimestreamBridge.openSettings(context),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.settings_rounded,
                          size: 18,
                          color: storedUserData?.name != null ? AppColors.cyan : Colors.white70,
                        ),
                        if (storedUserData?.name != null) ...[
                          const SizedBox(width: 6),
                          Text(storedUserData!.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Spotlight Hero Carousel
          _buildHero(heroList),
          const SizedBox(height: 20),

          // Scrollable Genre Pill Strip
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: kAllGenres.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final g = kAllGenres[i];
                return ActionChip(
                  backgroundColor: AppColors.surface,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.09)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  label: Text(g, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  onPressed: () {
                    if (widget.onSelectGenre != null) {
                      widget.onSelectGenre!(g);
                    } else {
                      widget.onJumpBrowse();
                    }
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Continue Watching Row with poster thumbnail + progress bar
          if (combinedHistory.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.history_rounded, size: 17, color: AppColors.cyan),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        AppStrings.t(widget.langCode, 'continueWatching'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (backendHistory.isEmpty)
                    TextButton(onPressed: widget.onClearHistory, child: const Text('Clear')),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 102,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: combinedHistory.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final h = combinedHistory[i];
                  final total = h.anime.episodes ?? 0;
                  final progress = total > 0 ? (h.lastEpisode / total).clamp(0.0, 1.0) : 0.35;
                  return InkWell(
                    onTap: () => widget.onOpenAnime(h.anime),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 268,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: h.anime.imageUrl.isNotEmpty
                                ? Image.network(
                                    h.anime.imageUrl,
                                    width: 58,
                                    height: 82,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 58,
                                      height: 82,
                                      color: AppColors.surface,
                                      child: const Icon(Icons.play_arrow_rounded, color: AppColors.primary),
                                    ),
                                  )
                                : Container(
                                    width: 58,
                                    height: 82,
                                    color: AppColors.surface,
                                    child: const Icon(Icons.play_arrow_rounded, color: AppColors.primary),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  h.anime.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  total > 0 ? 'Ep ${h.lastEpisode} / $total' : 'Resume · Ep ${h.lastEpisode}',
                                  style: const TextStyle(color: AppColors.cyan, fontSize: 11.5, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 4,
                                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 26),
          ],

          // Carousels
          if (airingThisSeason.isNotEmpty)
            _carouselSection('Airing This Season', Icons.bolt_rounded, AppColors.cyan, airingThisSeason),

          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else ...[
            _carouselSection(AppStrings.t(widget.langCode, 'trending'), Icons.local_fire_department_rounded, AppColors.pink, _trending),
            _carouselSection(AppStrings.t(widget.langCode, 'popular'), Icons.auto_awesome_rounded, AppColors.primary, _popular),
          ],

          _carouselSection(AppStrings.t(widget.langCode, 'openLicense'), Icons.verified_rounded, AppColors.success, AniListService.openLicenseLibrary),
        ],
      ),
    );
  }
}
