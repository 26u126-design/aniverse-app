import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ArchiveService {
  static const List<StreamingLink> officialYouTubeChannels = [
    StreamingLink(
      name: 'Muse India (Hindi / Eng Sub)',
      url: 'https://www.youtube.com/@MuseIndiaChannel/playlists',
      badge: 'India · Free',
    ),
    StreamingLink(
      name: 'Muse Asia',
      url: 'https://www.youtube.com/@MuseAsia/playlists',
      badge: 'Asia · Free',
    ),
    StreamingLink(
      name: 'Ani-One Asia',
      url: 'https://www.youtube.com/@AniOneAsia/playlists',
      badge: 'Asia · Free',
    ),
    StreamingLink(
      name: 'GundamInfo (Official)',
      url: 'https://www.youtube.com/@GundamInfo/playlists',
      badge: 'Global · Free',
    ),
    StreamingLink(
      name: 'TMS Anime Official',
      url: 'https://www.youtube.com/@TMSAnimeOfficial/playlists',
      badge: 'Global · Free',
    ),
    StreamingLink(
      name: 'Crunchyroll Official',
      url: 'https://www.youtube.com/@crunchyroll/playlists',
      badge: 'Global · Free',
    ),
  ];

  static Future<List<AnimeItem>> searchAnimation(String query) async {
    try {
      final q = Uri.encodeComponent('mediatype:movies AND (${query.isEmpty ? 'classic anime' : query}) AND format:MPEG4');
      final uri = Uri.parse(
        'https://archive.org/advancedsearch.php?q=$q&fl[]=identifier&fl[]=title&fl[]=year&fl[]=description&rows=12&page=1&output=json&sort[]=downloads+desc',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final docs = (json['response']?['docs'] as List?) ?? [];
        return List.generate(docs.length, (i) {
          final d = docs[i] as Map<String, dynamic>;
          final id = d['identifier']?.toString() ?? '';
          final title = d['title'] is List ? d['title'][0].toString() : (d['title']?.toString() ?? id);
          return AnimeItem(
            malId: 950000 + i,
            archiveId: id,
            title: title,
            type: 'Archive MP4',
            year: d['year']?.toString() ?? '',
            synopsis: (d['description']?.toString() ?? 'Public collection animation on Internet Archive.')
                .replaceAll(RegExp(r'<[^>]+>'), ''),
            genres: const ['Classic', 'Open Stream'],
            isOpenLicense: true,
            isArchive: true,
            license: 'Internet Archive Public Collection',
          );
        });
      }
    } catch (_) {
      // ignore
    }
    return const [];
  }

  static Future<List<EpisodeItem>> fetchMp4Episodes(String identifier) async {
    try {
      final res = await http
          .get(Uri.parse('https://archive.org/metadata/${Uri.encodeComponent(identifier)}'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final files = ((json['files'] as List?) ?? [])
            .where((f) => (f['name']?.toString().toLowerCase().endsWith('.mp4') ?? false))
            .toList();
        return List.generate(files.length, (i) {
          final name = files[i]['name'].toString();
          return EpisodeItem(
            number: i + 1,
            title: name.replaceAll(RegExp(r'\.mp4$', caseSensitive: false), ''),
            directUrl: 'https://archive.org/download/${Uri.encodeComponent(identifier)}/${Uri.encodeComponent(name)}',
          );
        });
      }
    } catch (_) {
      // ignore
    }
    return const [];
  }
}
