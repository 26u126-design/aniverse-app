import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/animestream_bridge.dart';
import '../theme/aniverse_theme.dart';

class WatchlistScreen extends StatefulWidget {
  final List<AnimeItem> watchlist;
  final ValueChanged<AnimeItem> onOpenAnime;
  final ValueChanged<AnimeItem> onRemove;
  final void Function(AnimeItem anime, String category) onChangeCategory;
  final String Function() onExportJson;

  const WatchlistScreen({
    super.key,
    required this.watchlist,
    required this.onOpenAnime,
    required this.onRemove,
    required this.onChangeCategory,
    required this.onExportJson,
  });

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  String _category = 'all';
  List<AnimeItem> _synced = [];
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _syncFromTracker();
  }

  Future<void> _syncFromTracker() async {
    setState(() => _syncing = true);
    final items = await AnimestreamBridge.fetchSyncedWatchlist();
    if (!mounted) return;
    setState(() {
      _synced = items;
      _syncing = false;
    });
  }

  Widget _statCard(String label, int count, IconData icon, Color accent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AniVerseTheme.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: const TextStyle(
                fontFamily: AniVerseTheme.displayFont,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontFamily: AniVerseTheme.bodyFont, fontSize: 11, color: AniVerseTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seenIds = <int>{};
    final combined = <AnimeItem>[];
    for (final item in [...widget.watchlist, ..._synced]) {
      final id = item.anilistId ?? item.malId;
      if (seenIds.add(id)) combined.add(item);
    }

    final watchingCount = combined.where((a) => a.listCategory == 'watching').length;
    final completedCount = combined.where((a) => a.listCategory == 'completed').length;
    final planCount = combined.where((a) => a.listCategory == 'plan').length;

    final filtered = _category == 'all'
        ? combined
        : combined.where((a) => a.listCategory == _category).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'My Watchlist',
              style: const TextStyle(fontFamily: AniVerseTheme.displayFont, fontSize: 26, fontWeight: FontWeight.w800),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _syncing ? null : _syncFromTracker,
                  icon: _syncing
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: const Text('Sync'),
                ),
                OutlinedButton.icon(
                  onPressed: () => AnimestreamBridge.openNativeLists(context),
                  icon: const Icon(Icons.cloud_done_rounded, size: 18),
                  label: const Text('AniList / MAL'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    final jsonText = widget.onExportJson();
                    Clipboard.setData(ClipboardData(text: jsonText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Watchlist JSON copied to clipboard!')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Export'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Watch Stats Summary Strip
        Row(
          children: [
            _statCard('Total', combined.length, Icons.library_books_rounded, AniVerseTheme.primary),
            const SizedBox(width: 10),
            _statCard('Watching', watchingCount, Icons.play_circle_rounded, AniVerseTheme.cyan),
            const SizedBox(width: 10),
            _statCard('Done', completedCount, Icons.check_circle_rounded, AniVerseTheme.success),
            const SizedBox(width: 10),
            _statCard('Planned', planCount, Icons.bookmark_rounded, AniVerseTheme.pink),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kWatchlistCategories
              .map((c) => ChoiceChip(
                    label: Text(c['label']!),
                    selected: _category == c['id'],
                    onSelected: (_) => setState(() => _category = c['id']!),
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No anime in this category yet. Tap "+ Watchlist" on any anime to save it.',
              style: TextStyle(color: AniVerseTheme.textMuted),
            ),
          )
        else
          ...filtered.map(
            (a) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: a.imageUrl.isNotEmpty
                      ? Image.network(
                          a.imageUrl,
                          width: 48,
                          height: 68,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.bookmark_rounded, color: AniVerseTheme.pink),
                        )
                      : const Icon(Icons.bookmark_rounded, color: AniVerseTheme.pink),
                ),
                title: Text(
                  a.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: AniVerseTheme.bodyFont, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [a.type, if (a.episodes != null) '${a.episodes} ep', if (a.score != null) '★ ${a.score!.toStringAsFixed(1)}'].join(' · '),
                  style: const TextStyle(fontSize: 12, color: AniVerseTheme.textMuted),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButton<String>(
                      value: a.listCategory,
                      dropdownColor: AniVerseTheme.card,
                      underline: const SizedBox.shrink(),
                      items: kWatchlistCategories
                          .where((c) => c['id'] != 'all')
                          .map((c) => DropdownMenuItem(value: c['id'], child: Text(c['label']!, style: const TextStyle(fontSize: 12))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) widget.onChangeCategory(a, v);
                      },
                    ),
                    IconButton(
                      tooltip: 'Watch',
                      onPressed: () => widget.onOpenAnime(a),
                      icon: const Icon(Icons.play_arrow_rounded, color: AniVerseTheme.primary),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: () => widget.onRemove(a),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
