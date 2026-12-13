import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/anilist_service.dart';

class ScheduleScreen extends StatefulWidget {
  final ValueChanged<AnimeItem> onOpenAnime;
  const ScheduleScreen({super.key, required this.onOpenAnime});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  String _day = 'Sunday';

  @override
  Widget build(BuildContext context) {
    final items = AniListService.fallbackAnime.where((a) => a.airingDay == _day).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text('Weekly Airing Schedule', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _days
              .map((d) => ChoiceChip(
                    label: Text(d),
                    selected: _day == d,
                    onSelected: (_) => setState(() => _day = d),
                  ))
              .toList(),
        ),
        const SizedBox(height: 20),
        if (items.isEmpty)
          const Text('No scheduled shows in the offline demo list for this day.',
              style: TextStyle(color: AppColors.textMuted))
        else
          ...items.map((a) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.live_tv_rounded, color: AppColors.primary),
                  title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${a.type} · ${a.genres.join(', ')}'),
                  trailing: FilledButton.tonal(
                    onPressed: () => widget.onOpenAnime(a),
                    child: const Text('Watch'),
                  ),
                ),
              )),
      ],
    );
  }
}
