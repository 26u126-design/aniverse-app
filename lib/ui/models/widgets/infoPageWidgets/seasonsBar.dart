import 'package:animestream/core/app/runtimeDatas.dart';
import 'package:animestream/ui/models/providers/infoProvider.dart';
import 'package:animestream/ui/pages/info.dart';
import 'package:flutter/material.dart';

/// Displays all related seasons (Prequel / Sequel / Side Story) right above the
/// episode list so Season 1, Season 2, etc. are immediately visible and 1-tap switchable.
class SeasonsBar extends StatelessWidget {
  final InfoProvider provider;
  const SeasonsBar({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final relatedSeasons = provider.data.related.where((r) {
      final rel = (r.relationType ?? '').toUpperCase();
      final isAnime = r.type.toUpperCase() == 'ANIME';
      return isAnime && (rel == 'PREQUEL' || rel == 'SEQUEL' || rel == 'SIDE_STORY' || rel == 'PARENT');
    }).toList();

    if (relatedSeasons.isEmpty) return const SizedBox.shrink();

    final currentTitle = provider.data.title['english'] ?? provider.data.title['romaji'] ?? 'Current';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            // Current Season Pill
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: appTheme.accentColor,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white),
                  const SizedBox(width: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      currentTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            // Prequel / Sequel / Related Season Pills
            ...relatedSeasons.map((rel) {
              final title = rel.title['english'] ?? rel.title['romaji'] ?? 'Season';
              final badge = switch ((rel.relationType ?? '').toUpperCase()) {
                'PREQUEL' => 'Prev',
                'SEQUEL' => 'Next',
                'SIDE_STORY' => 'Side',
                _ => 'Related',
              };
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  backgroundColor: appTheme.backgroundSubColor,
                  side: BorderSide(color: Colors.white.withAlpha(30)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  label: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: Text(
                      '$badge · $title',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: appTheme.textMainColor, fontWeight: FontWeight.w600),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => Info(
                          id: rel.id,
                          initialSection: InfoView.watch,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
