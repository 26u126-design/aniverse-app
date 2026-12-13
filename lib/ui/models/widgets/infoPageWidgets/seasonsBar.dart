import 'package:animestream/aniverse/theme/aniverse_theme.dart';
import 'package:animestream/core/database/anilist/franchiseResolver.dart';
import 'package:animestream/ui/models/providers/infoProvider.dart';
import 'package:animestream/ui/pages/info.dart';
import 'package:flutter/material.dart';

/// Displays the FULL chronological franchise watch order (Season 1, Season 2,
/// Season 3, Movies, OVAs) with episode counts and year right above Episodes,
/// cached per franchise so switching seasons is instant.
class SeasonsBar extends StatefulWidget {
  final InfoProvider provider;
  const SeasonsBar({super.key, required this.provider});

  @override
  State<SeasonsBar> createState() => _SeasonsBarState();
}

class _SeasonsBarState extends State<SeasonsBar> {
  List<FranchiseEntry> _seasons = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SeasonsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.provider.id != widget.provider.id) {
      _load();
    }
  }

  Future<void> _load() async {
    final res = await FranchiseResolver.resolveFranchise(widget.provider.id);
    if (!mounted) return;
    setState(() {
      _seasons = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox.shrink();
    }
    if (_seasons.length <= 1) {
      return const SizedBox.shrink();
    }

    int tvCounter = 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Row(
              children: [
                const Icon(Icons.layers_rounded, size: 16, color: AniVerseTheme.cyan),
                const SizedBox(width: 6),
                Text(
                  'All Seasons & Movies (${_seasons.length})',
                  style: const TextStyle(
                    fontFamily: AniVerseTheme.displayFont,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AniVerseTheme.textMain,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _seasons.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final entry = _seasons[i];
                final isCurrent = entry.id == widget.provider.id;
                if (entry.format.toUpperCase() == 'TV') tvCounter++;
                final label = entry.shortLabel(tvCounter);
                final epPart = entry.episodes != null ? ' · ${entry.episodes} ep' : '';
                final yearPart = entry.year != null ? ' (${entry.year})' : '';

                return InkWell(
                  onTap: isCurrent
                      ? null
                      : () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => Info(
                                id: entry.id,
                                initialSection: InfoView.watch,
                              ),
                            ),
                          );
                        },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: isCurrent ? AniVerseTheme.brandGradient : null,
                      color: isCurrent ? null : AniVerseTheme.surface,
                      border: Border.all(
                        color: isCurrent ? Colors.transparent : AniVerseTheme.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCurrent) ...[
                          const Icon(Icons.play_arrow_rounded, size: 15, color: Colors.white),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          '$label$epPart$yearPart',
                          style: TextStyle(
                            fontFamily: AniVerseTheme.bodyFont,
                            fontSize: 12,
                            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                            color: isCurrent ? Colors.white : AniVerseTheme.textMain,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
