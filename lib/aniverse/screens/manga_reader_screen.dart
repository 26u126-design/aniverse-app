import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';

class MangaReaderScreen extends StatefulWidget {
  final MangaItem manga;
  const MangaReaderScreen({super.key, required this.manga});

  @override
  State<MangaReaderScreen> createState() => _MangaReaderScreenState();
}

class _MangaReaderScreenState extends State<MangaReaderScreen> {
  String _mode = 'vertical'; // vertical | single | double
  bool _rtl = true;
  double _zoom = 1.0;
  int _chapter = 1;
  int _page = 0;
  List<String> _localImages = [];

  static const _officialSources = [
    StreamingLink(name: 'MANGA Plus by Shueisha', url: 'https://mangaplus.shueisha.co.jp/search_result?keyword='),
    StreamingLink(name: 'VIZ Media', url: 'https://www.viz.com/search?search='),
    StreamingLink(name: 'Webtoon (Official Free)', url: 'https://www.webtoons.com/en/search?keyword='),
    StreamingLink(name: 'Internet Archive Comics', url: 'https://archive.org/search?query='),
  ];

  Future<void> _loadLocalFolder() async {
    final res = await FilePicker.getDirectoryPath();
    if (res == null) return;
    final dir = Directory(res);
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'\.(jpe?g|png|webp|gif)$', caseSensitive: false).hasMatch(f.path))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    if (mounted) {
      setState(() {
        _localImages = files.map((f) => f.path).toList();
        _page = 0;
      });
    }
  }

  Future<void> _launch(String base, String title) async {
    final uri = Uri.tryParse('$base${Uri.encodeComponent(title)}');
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildPreviewCard(int idx) {
    return Container(
      width: 680 * _zoom,
      height: 460 * _zoom,
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24, width: 2),
        gradient: const LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.manga.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Chapter $_chapter · Page ${idx + 1} / 4 · ${_mode.toUpperCase()} · ${_rtl ? 'RTL' : 'LTR'}',
                style: const TextStyle(color: AppColors.cyan)),
            const SizedBox(height: 14),
            const Text('Use "Load Manga Folder" to read local JPG / PNG / WebP pages ad-free',
                style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _localImages.isNotEmpty ? _localImages.length : 4;

    Widget buildPage(int idx) {
      if (_localImages.isNotEmpty) {
        return Padding(
          padding: const EdgeInsets.all(8),
          child: Image.file(File(_localImages[idx]), width: 680 * _zoom, fit: BoxFit.contain),
        );
      }
      return _buildPreviewCard(idx);
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text('${widget.manga.title} — Ch $_chapter'),
        actions: [
          TextButton.icon(
            onPressed: _loadLocalFolder,
            icon: const Icon(Icons.folder_open_rounded),
            label: const Text('Load Manga Folder'),
          ),
          IconButton(
            onPressed: _chapter > 1 ? () => setState(() => _chapter--) : null,
            icon: const Icon(Icons.chevron_left_rounded),
            tooltip: 'Previous Chapter',
          ),
          IconButton(
            onPressed: () => setState(() => _chapter++),
            icon: const Icon(Icons.chevron_right_rounded),
            tooltip: 'Next Chapter',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.surface,
            child: Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'vertical', label: Text('Vertical')),
                    ButtonSegment(value: 'single', label: Text('Single')),
                    ButtonSegment(value: 'double', label: Text('Double')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
                ActionChip(
                  label: Text('Dir: ${_rtl ? 'RTL' : 'LTR'}'),
                  onPressed: () => setState(() => _rtl = !_rtl),
                ),
                IconButton(
                  onPressed: () => setState(() => _zoom = (_zoom - 0.15).clamp(0.55, 1.8)),
                  icon: const Icon(Icons.zoom_out_rounded),
                ),
                Text('${(_zoom * 100).round()}%'),
                IconButton(
                  onPressed: () => setState(() => _zoom = (_zoom + 0.15).clamp(0.55, 1.8)),
                  icon: const Icon(Icons.zoom_in_rounded),
                ),
                if (_mode != 'vertical') ...[
                  IconButton(
                    onPressed: _page > 0 ? () => setState(() => _page -= _mode == 'double' ? 2 : 1) : null,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Text('${_page + 1} / $total'),
                  IconButton(
                    onPressed: _page + 1 < total ? () => setState(() => _page += _mode == 'double' ? 2 : 1) : null,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (_mode == 'vertical')
                    ...List.generate(total, buildPage)
                  else if (_mode == 'double')
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_rtl && _page + 1 < total) Flexible(child: buildPage(_page + 1)),
                        Flexible(child: buildPage(_page.clamp(0, total - 1))),
                        if (!_rtl && _page + 1 < total) Flexible(child: buildPage(_page + 1)),
                      ],
                    )
                  else
                    buildPage(_page.clamp(0, total - 1)),
                  const SizedBox(height: 24),
                  const Text('Official Free Legal Manga Sources',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _officialSources
                        .map((s) => ActionChip(
                              avatar: const Icon(Icons.open_in_new_rounded, size: 16, color: AppColors.success),
                              label: Text(s.name),
                              onPressed: () => _launch(s.url, widget.manga.title),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
