import 'package:flutter/material.dart';
import 'package:animestream/core/database/handler/handler.dart';
import '../models/models.dart';
import '../services/anilist_service.dart';
import '../theme/aniverse_theme.dart';

class BrowseScreen extends StatefulWidget {
  final ValueChanged<AnimeItem> onOpenAnime;
  final String? initialGenre;
  const BrowseScreen({super.key, required this.onOpenAnime, this.initialGenre});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedGenre;
  String? _selectedFormat;
  String _sort = 'POPULARITY_DESC';
  List<AnimeItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedGenre = widget.initialGenre;
    _load();
  }

  @override
  void didUpdateWidget(covariant BrowseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialGenre != oldWidget.initialGenre && widget.initialGenre != null) {
      _selectedGenre = widget.initialGenre;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final query = _searchCtrl.text.trim();
    List<AnimeItem> res = [];

    if (query.isNotEmpty && _selectedGenre == null && _selectedFormat == null) {
      try {
        final dbResults = await DatabaseHandler().search(query);
        res = dbResults
            .map(
              (r) => AnimeItem(
                malId: r.id,
                anilistId: r.id,
                title: r.title['english'] ?? r.title['romaji'] ?? 'Untitled',
                titleJapanese: r.title['native'] ?? '',
                episodes: r.totalEpisodes,
                score: r.rating,
                imageUrl: r.cover,
                type: 'TV',
              ),
            )
            .toList();
      } catch (_) {
        res = [];
      }
    }

    if (res.isEmpty) {
      res = await AniListService.searchAnime(
        query: query,
        genre: _selectedGenre,
        format: _selectedFormat,
        sort: _sort,
      );
    }

    if (!mounted) return;
    setState(() {
      _items = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Discover & Browse',
          style: TextStyle(fontFamily: AniVerseTheme.displayFont, fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Filter by genre, format, and popularity across AniList',
          style: TextStyle(fontFamily: AniVerseTheme.bodyFont, fontSize: 13, color: AniVerseTheme.textMuted),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _load(),
                style: const TextStyle(fontFamily: AniVerseTheme.bodyFont, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search anime (e.g. Beerus, Frieren, One Piece)...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _load();
                          },
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton.icon(
              onPressed: _load,
              style: FilledButton.styleFrom(
                backgroundColor: AniVerseTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Apply'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AniVerseTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AniVerseTheme.border),
              ),
              child: DropdownButton<String?>(
                value: _selectedGenre,
                underline: const SizedBox.shrink(),
                dropdownColor: AniVerseTheme.card,
                hint: const Text('Genre'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Genres')),
                  ...kAllGenres.map((g) => DropdownMenuItem(value: g, child: Text(g))),
                ],
                onChanged: (v) {
                  setState(() => _selectedGenre = v);
                  _load();
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AniVerseTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AniVerseTheme.border),
              ),
              child: DropdownButton<String?>(
                value: _selectedFormat,
                underline: const SizedBox.shrink(),
                dropdownColor: AniVerseTheme.card,
                hint: const Text('Format'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Formats')),
                  DropdownMenuItem(value: 'TV', child: Text('TV')),
                  DropdownMenuItem(value: 'MOVIE', child: Text('Movie')),
                  DropdownMenuItem(value: 'OVA', child: Text('OVA')),
                  DropdownMenuItem(value: 'ONA', child: Text('ONA')),
                ],
                onChanged: (v) {
                  setState(() => _selectedFormat = v);
                  _load();
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AniVerseTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AniVerseTheme.border),
              ),
              child: DropdownButton<String>(
                value: _sort,
                underline: const SizedBox.shrink(),
                dropdownColor: AniVerseTheme.card,
                items: const [
                  DropdownMenuItem(value: 'POPULARITY_DESC', child: Text('Most Popular')),
                  DropdownMenuItem(value: 'SCORE_DESC', child: Text('Highest Rated')),
                  DropdownMenuItem(value: 'TRENDING_DESC', child: Text('Trending Now')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _sort = v);
                    _load();
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: CircularProgressIndicator(color: AniVerseTheme.primary),
            ),
          )
        else if (_items.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text('No anime found. Try another search or genre.', style: TextStyle(color: AniVerseTheme.textMuted)),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 190,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.66,
            ),
            itemBuilder: (_, i) {
              final a = _items[i];
              return InkWell(
                onTap: () => widget.onOpenAnime(a),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  decoration: BoxDecoration(
                    color: AniVerseTheme.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AniVerseTheme.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (a.imageUrl.isNotEmpty)
                        Image.network(
                          a.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.play_arrow_rounded, size: 42)),
                        )
                      else
                        const Center(child: Icon(Icons.play_arrow_rounded, size: 42)),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.45, 1.0],
                            colors: [Colors.transparent, Color(0xEE07070E)],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.black.withValues(alpha: 0.68),
                          ),
                          child: Text(a.type, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      if (a.score != null && a.score! > 0)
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
                                Text(a.score!.toStringAsFixed(1), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              a.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AniVerseTheme.bodyFont,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                height: 1.2,
                              ),
                            ),
                            if (a.episodes != null || a.year.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                [
                                  if (a.year.isNotEmpty) a.year,
                                  if (a.episodes != null) '${a.episodes} ep',
                                ].join(' · '),
                                style: const TextStyle(fontSize: 10.5, color: AniVerseTheme.textMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
