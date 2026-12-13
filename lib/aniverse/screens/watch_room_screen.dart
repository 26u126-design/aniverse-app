import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import '../models/models.dart';
import '../services/animestream_bridge.dart';
import '../services/aniskip_service.dart';
import '../services/archive_service.dart';
import '../services/storage_service.dart';

class WatchRoomScreen extends StatefulWidget {
  final AnimeItem? anime;
  final StorageService storage;
  final List<SourcePlugin> plugins;
  final String langCode;
  final String subDub;
  final bool isInWatchlist;
  final ValueChanged<AnimeItem> onToggleWatchlist;
  final ValueChanged<DownloadItem> onAddDownload;
  final ValueChanged<String> onChangeLang;
  final ValueChanged<String> onChangeSubDub;
  final void Function(AnimeItem anime, int episode)? onRecordHistory;

  const WatchRoomScreen({
    super.key,
    required this.anime,
    required this.storage,
    required this.plugins,
    required this.langCode,
    required this.subDub,
    required this.isInWatchlist,
    required this.onToggleWatchlist,
    required this.onAddDownload,
    required this.onChangeLang,
    required this.onChangeSubDub,
    this.onRecordHistory,
  });

  @override
  State<WatchRoomScreen> createState() => _WatchRoomScreenState();
}

class _WatchRoomScreenState extends State<WatchRoomScreen> {
  int _currentEp = 1;
  bool _autoNext = true;
  bool _theaterMode = false;
  String _epFilter = '';
  SkipTimes _skipTimes = const SkipTimes(source: 'manual', opStart: 0, opEnd: 85);
  List<EpisodeItem> _episodes = [];
  Set<int> _watched = {};
  List<WatchNote> _notes = [];
  final _customUrlCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initAnime();
  }

  @override
  void didUpdateWidget(covariant WatchRoomScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anime?.malId != widget.anime?.malId) {
      _currentEp = 1;
      _initAnime();
    }
  }

  Future<void> _initAnime() async {
    final anime = widget.anime;
    if (anime == null) return;
    _watched = widget.storage.getWatchedEpisodes(anime.malId);
    _notes = widget.storage.getNotes(anime.malId);
    widget.onRecordHistory?.call(anime, _currentEp);

    if (anime.isArchive && anime.archiveId != null) {
      final eps = await ArchiveService.fetchMp4Episodes(anime.archiveId!);
      if (mounted && eps.isNotEmpty) {
        setState(() => _episodes = eps);
      }
    } else {
      final count = (anime.episodes ?? 12).clamp(1, 100);
      setState(() {
        _episodes = List.generate(count, (i) => EpisodeItem(number: i + 1, title: 'Episode ${i + 1}'));
      });
    }

    final skip = await AniSkipService.fetchSkipTimes(anime.malId, _currentEp);
    if (mounted) setState(() => _skipTimes = skip);
  }

  Future<void> _selectEp(int ep) async {
    final anime = widget.anime;
    if (anime == null) return;
    setState(() => _currentEp = ep);
    widget.onRecordHistory?.call(anime, ep);
    final skip = await AniSkipService.fetchSkipTimes(anime.malId, ep);
    if (mounted) setState(() => _skipTimes = skip);
  }

  void _skipEndingNext() {
    final anime = widget.anime;
    if (anime == null) return;
    _watched.add(_currentEp);
    widget.storage.saveWatchedEpisodes(anime.malId, _watched);
    if (_currentEp < _episodes.length) {
      _selectEp(_currentEp + 1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Skipped Ending → Episode $_currentEp')),
      );
    } else {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You are on the latest episode!')),
      );
    }
  }

  Future<void> _pickLocalVideo() async {
    final res = await FilePicker.pickFiles(type: FileType.video);
    if (res.isEmpty) return;
    final file = res.first;
    final path = file.path;
    if (path != null && mounted) {
      await AnimestreamBridge.playDirectStream(
        context,
        url: path,
        title: file.name,
        isLocal: true,
      );
    }
  }

  Future<void> _pickLocalFolder() async {
    final path = await FilePicker.getDirectoryPath();
    if (path == null) return;
    final dir = Directory(path);
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'\.(mp4|webm|mkv|mov|m4v)$', caseSensitive: false).hasMatch(f.path))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    if (files.isEmpty || !mounted) return;
    setState(() {
      _episodes = List.generate(
        files.length,
        (i) => EpisodeItem(
          number: i + 1,
          title: files[i].uri.pathSegments.last,
          directUrl: files[i].path,
          isLocal: true,
        ),
      );
      _currentEp = 1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Loaded ${files.length} local episodes into sidebar!')),
    );
  }

  void _addNote() {
    final anime = widget.anime;
    final text = _noteCtrl.text.trim();
    if (anime == null || text.isEmpty) return;
    final note = WatchNote(
      id: 'n-${DateTime.now().millisecondsSinceEpoch}',
      episode: _currentEp,
      text: text,
      createdAt: DateTime.now().toIso8601String(),
    );
    setState(() {
      _notes.insert(0, note);
      _noteCtrl.clear();
    });
    widget.storage.saveNotes(anime.malId, _notes);
  }

  Future<void> _launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final anime = widget.anime;
    if (anime == null) {
      return const Center(
        child: Text('Select any anime from Home, Free Streams, or All Genres to open the Watch Room.',
            style: TextStyle(color: AppColors.textMuted)),
      );
    }

    final langLabel = kSupportedLanguages.firstWhere(
      (l) => l['code'] == widget.langCode,
      orElse: () => {'label': 'English'},
    )['label']!;
    final enabledPlugins = widget.plugins.where((p) => p.enabled).toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(anime.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                        Text('Episode $_currentEp · ${widget.subDub.toUpperCase()} · $langLabel · AniSkip: ${_skipTimes.source}',
                            style: const TextStyle(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _theaterMode = !_theaterMode),
                        icon: Icon(_theaterMode ? Icons.fullscreen_exit : Icons.width_wide_rounded),
                        label: Text(_theaterMode ? 'Exit Theater' : 'Theater'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final directUrl = anime.directUrl;
                          if (directUrl != null && directUrl.isNotEmpty) {
                            await AnimestreamBridge.enqueueDownload(
                              directUrl,
                              '${anime.title}_EP$_currentEp',
                            );
                          }
                          widget.onAddDownload(DownloadItem(
                            id: 'dl-${DateTime.now().millisecondsSinceEpoch}',
                            title: '${anime.title} — Ep $_currentEp',
                            url: directUrl ?? 'https://myanimelist.net/anime/${anime.malId}',
                            language: langLabel,
                            quality: anime.isOpenLicense ? '1080p HD' : 'Bookmark',
                          ));
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Saved to Downloads Queue')),
                          );
                        },
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Save / DL'),
                      ),
                      FilledButton.icon(
                        onPressed: () => widget.onToggleWatchlist(anime),
                        icon: Icon(widget.isInWatchlist ? Icons.check : Icons.add),
                        label: Text(widget.isInWatchlist ? 'In Watchlist' : 'Watchlist'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Cinema Player Box
              Container(
                height: 360,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x22FFFFFF)),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.ondemand_video_rounded, size: 60, color: AppColors.primary),
                      const SizedBox(height: 10),
                      Text(
                        anime.isOpenLicense && anime.directUrl != null
                            ? 'Open-License Direct HD Stream Ready'
                            : 'Select a Free Official Source or Local Video',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        children: [
                          if (anime.directUrl != null)
                            FilledButton.icon(
                              onPressed: () => AnimestreamBridge.playDirectStream(
                                context,
                                url: anime.directUrl!,
                                title: anime.title,
                                episode: _currentEp,
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Play In Player'),
                            ),
                          if (!anime.isOpenLicense && !anime.isArchive && (anime.anilistId ?? anime.malId) > 0)
                            FilledButton.icon(
                              onPressed: () => AnimestreamBridge.openAnimeInfo(
                                context,
                                anime.anilistId ?? anime.malId,
                                openToWatch: true,
                              ),
                              icon: const Icon(Icons.live_tv_rounded),
                              label: const Text('Stream via Animestream'),
                            ),
                          if (anime.trailerUrl.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () => _launch(anime.trailerUrl),
                              icon: const Icon(Icons.movie_rounded),
                              label: const Text('Official Trailer'),
                            ),
                          OutlinedButton.icon(
                            onPressed: _pickLocalVideo,
                            icon: const Icon(Icons.video_file_rounded),
                            label: const Text('Open Local Video'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _pickLocalFolder,
                            icon: const Icon(Icons.folder_open_rounded),
                            label: const Text('Open Folder (All Eps)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Controls Toolbar (SUB/DUB, Language, Skip Intro, Skip Ending -> Next)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'sub', label: Text('SUB')),
                      ButtonSegment(value: 'dub', label: Text('DUB')),
                    ],
                    selected: {widget.subDub},
                    onSelectionChanged: (s) => widget.onChangeSubDub(s.first),
                  ),
                  DropdownButton<String>(
                    value: widget.langCode,
                    items: kSupportedLanguages
                        .map((l) => DropdownMenuItem(value: l['code'], child: Text(l['native']!)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) widget.onChangeLang(v);
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.fast_forward_rounded, size: 16),
                    label: Text('Skip Intro (${_skipTimes.opEnd?.toInt() ?? 85}s)'),
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Skipped Intro to ${_skipTimes.opEnd?.toInt() ?? 85}s (${_skipTimes.source})')),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.skip_next_rounded, size: 16),
                    label: const Text('Skip Ending → Next Ep'),
                    onPressed: _skipEndingNext,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customUrlCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Paste authorized MP4 / WebM / M3U8 / YouTube URL...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final u = _customUrlCtrl.text.trim();
                      if (u.isEmpty) return;
                      if (u.contains('youtube.com') || u.contains('youtu.be')) {
                        _launch(u);
                      } else {
                        AnimestreamBridge.playDirectStream(
                          context,
                          url: u,
                          title: anime.title,
                          episode: _currentEp,
                        );
                      }
                    },
                    child: const Text('Open Stream'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text('Official Free Streaming Sources', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: enabledPlugins.map((p) {
                  final q = '${anime.title} episode $_currentEp ${widget.subDub} $langLabel';
                  return ActionChip(
                    avatar: const Icon(Icons.open_in_new_rounded, size: 16, color: AppColors.cyan),
                    label: Text('${p.name} · ${widget.subDub.toUpperCase()}'),
                    onPressed: () => _launch(p.resolveUrl(q)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              const Text('Watch Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _noteCtrl,
                      onSubmitted: (_) => _addNote(),
                      decoration: const InputDecoration(
                        hintText: 'Add a note for this episode...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(onPressed: _addNote, child: const Text('Add Note')),
                ],
              ),
              const SizedBox(height: 8),
              ..._notes.where((n) => n.episode == _currentEp).map(
                    (n) => ListTile(
                      dense: true,
                      leading: Text('EP ${n.episode}', style: const TextStyle(color: AppColors.cyan)),
                      title: Text(n.text),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          setState(() => _notes.removeWhere((x) => x.id == n.id));
                          widget.storage.saveNotes(anime.malId, _notes);
                        },
                      ),
                    ),
                  ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(anime.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(anime.synopsis.isEmpty ? 'No synopsis available.' : anime.synopsis,
                          style: const TextStyle(color: AppColors.textMuted)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        children: anime.genres.map((g) => Chip(label: Text(g))).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Episode Sidebar
        if (!_theaterMode)
          Container(
            width: 280,
            color: AppColors.surface,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Episodes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Row(
                      children: [
                        const Text('Auto-next', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        Switch(value: _autoNext, onChanged: (v) => setState(() => _autoNext = v)),
                      ],
                    ),
                  ],
                ),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Filter episode #...',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _epFilter = v.trim().toLowerCase()),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _currentEp > 1 ? () => _selectEp(_currentEp - 1) : null,
                        child: const Text('← Prev'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _currentEp < _episodes.length ? () => _selectEp(_currentEp + 1) : null,
                        child: const Text('Next →'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: _episodes.length,
                    itemBuilder: (_, i) {
                      final ep = _episodes[i];
                      if (_epFilter.isNotEmpty &&
                          !ep.number.toString().contains(_epFilter) &&
                          !ep.title.toLowerCase().contains(_epFilter)) {
                        return const SizedBox.shrink();
                      }
                      final isCurrent = ep.number == _currentEp;
                      final isWatched = _watched.contains(ep.number);
                      return ListTile(
                        dense: true,
                        selected: isCurrent,
                        selectedTileColor: AppColors.primary.withValues(alpha: 0.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        leading: Text('EP ${ep.number}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                        title: Text(ep.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: IconButton(
                          icon: Icon(isWatched ? Icons.check_circle : Icons.circle_outlined,
                              size: 18, color: isWatched ? AppColors.success : AppColors.textMuted),
                          onPressed: () {
                            setState(() {
                              if (isWatched) {
                                _watched.remove(ep.number);
                              } else {
                                _watched.add(ep.number);
                              }
                            });
                            widget.storage.saveWatchedEpisodes(anime.malId, _watched);
                          },
                        ),
                        onTap: () {
                          _selectEp(ep.number);
                          if (ep.directUrl != null && ep.directUrl!.isNotEmpty) {
                            AnimestreamBridge.playDirectStream(
                              context,
                              url: ep.directUrl!,
                              title: '${anime.title} — ${ep.title}',
                              episode: ep.number,
                              isLocal: ep.isLocal,
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
