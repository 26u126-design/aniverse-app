import 'package:animestream/aniverse/theme/aniverse_theme.dart';
import 'package:animestream/ui/models/providers/infoProvider.dart';
import 'package:flutter/material.dart';

/// Rich episode toolbar inspired by AnymeX / Dantotsu:
/// - Airing countdown pill (when next episode is scheduled)
/// - Live search by episode number or title
/// - Filter pills (All, Unwatched, Watched, Dub, Filler)
/// - Sort toggle (Oldest <-> Newest)
class EpisodeToolbar extends StatelessWidget {
  final InfoProvider provider;
  const EpisodeToolbar({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final countdown = provider.nextEpisodeCountdown;
    final filters = const <(EpisodeFilterMode, String)>[
      (EpisodeFilterMode.all, 'All'),
      (EpisodeFilterMode.unwatched, 'Unwatched'),
      (EpisodeFilterMode.watched, 'Watched'),
      (EpisodeFilterMode.dub, 'Dub'),
      (EpisodeFilterMode.filler, 'Filler'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (countdown != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AniVerseTheme.cyan.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AniVerseTheme.cyan.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.schedule_rounded, size: 15, color: AniVerseTheme.cyan),
                  const SizedBox(width: 6),
                  Text(
                    countdown,
                    style: const TextStyle(
                      fontFamily: AniVerseTheme.bodyFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AniVerseTheme.cyan,
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    onChanged: (v) => provider.episodeSearchQuery = v,
                    style: const TextStyle(fontFamily: AniVerseTheme.bodyFont, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search episode # or title...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      filled: true,
                      fillColor: AniVerseTheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AniVerseTheme.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AniVerseTheme.border),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: provider.episodesDescending ? 'Newest first' : 'Oldest first',
                child: InkWell(
                  onTap: provider.toggleEpisodeSort,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AniVerseTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AniVerseTheme.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          provider.episodesDescending
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          size: 16,
                          color: AniVerseTheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          provider.episodesDescending ? 'New' : 'Old',
                          style: const TextStyle(fontFamily: AniVerseTheme.bodyFont, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final (mode, label) = filters[i];
                final selected = provider.episodeFilter == mode;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  selectedColor: AniVerseTheme.primary.withValues(alpha: 0.28),
                  side: BorderSide(
                    color: selected ? AniVerseTheme.primary : AniVerseTheme.border,
                  ),
                  labelStyle: TextStyle(
                    fontFamily: AniVerseTheme.bodyFont,
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : AniVerseTheme.textMuted,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => provider.episodeFilter = mode,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
