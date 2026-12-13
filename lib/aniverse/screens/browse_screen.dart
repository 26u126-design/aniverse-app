import 'package:flutter/material.dart';
import 'package:animestream/core/database/handler/handler.dart';
import '../models/models.dart';
import '../services/anilist_service.dart';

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

    // Use Animestream's active database handler (AniList / MAL / Simkl) for text search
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
      padding: const EdgeInsets.all(24),
      children: [
        const Text('All Anime & Genres', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 260,
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _load(),
                decoration: const InputDecoration(
                  hintText: 'Search anime...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            DropdownButton<String?>(
              value: _selectedGenre,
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
            DropdownButton<String?>(
              value: _selectedFormat,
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
            DropdownButton<String>(
              value: _sort,
              items: const [
                DropdownMenuItem(value: 'POPULARITY_DESC', child: Text('Popularity')),
                DropdownMenuItem(value: 'SCORE_DESC', child: Text('Highest Rated')),
                DropdownMenuItem(value: 'TRENDING_DESC', child: Text('Trending')),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() => _sort = v);
                  _load();
                }
              },
            ),
            FilledButton(onPressed: _load, child: const Text('Apply')),
          ],
        ),
        const SizedBox(height: 20),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.68,
            ),
            itemBuilder: (_, i) {
              final a = _items[i];
              return InkWell(
                onTap: () => widget.onOpenAnime(a),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x14FFFFFF)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: a.imageUrl.isNotEmpty
                            ? Image.network(a.imageUrl, width: double.infinity, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.play_arrow, size: 40)))
                            : const Center(child: Icon(Icons.play_arrow, size: 40)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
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
