import 'dart:convert';

import 'package:animestream/core/anime/extractors/type.dart';
import 'package:animestream/core/anime/providers/models.dart';
import 'package:html/parser.dart';
import 'package:animestream/core/network/network.dart';

class VidtubeExtractor implements AnimeExtractor {
  @override
  Future<List<VideoStream>> extract(String streamUrl,
      {String quality = "multi-quality", String? server}) async {
    final headers = {
      "X-Requested-With": "XMLHttpRequest",
    };

    final uri = Uri.parse(streamUrl);
    final streamSite = await get(
      uri,
      cacheDuration: const Duration(minutes: 30),
    );

    final doc = parse(streamSite.body);

    final id = doc.getElementById("megaplay-player")?.attributes['data-id'];

    if (id == null) {
      throw Exception("Failed to extract video ID from the video page.");
    }

    final type = uri.pathSegments.last;

    final finalResponse = await get(
      Uri.parse("https://vidtube.site/stream/getSourcesNew?id=$id&type=$type"),
      headers: headers,
      cacheDuration: const Duration(hours: 1),
    );
    final jsonResponse = jsonDecode(finalResponse.body);

    final sources = jsonResponse['sources'];
    final rawTracks = jsonResponse['tracks'];
    final subs = rawTracks is List
        ? List.castFrom(rawTracks).where((t) => t is Map && t['kind'] == "captions").toList()
        : <dynamic>[];

    // Handle sources as either Map or List
    String? playlist;
    if (sources is Map) {
      playlist = sources['file']?.toString();
    } else if (sources is List && sources.isNotEmpty && sources.first is Map) {
      playlist = sources.first['file']?.toString();
    }

    if (playlist == null || playlist.isEmpty) {
      throw Exception("No video sources found.");
    }

    String? sub;
    for (final s in subs) {
      final lang = (s['lang'] ?? s['label'] ?? '').toString().toLowerCase();
      if (lang.contains('english')) {
        sub = s['file']?.toString();
        break;
      }
    }
    if (sub == null || sub.isEmpty) {
      for (final s in subs) {
        if (s['default'] == true) {
          sub = s['file']?.toString();
          break;
        }
      }
    }

    final videStream = VideoStream(
        quality: quality,
        url: playlist,
        server: server ?? "vidtube",
        backup: false,
        subtitle: sub,
        subtitleFormat: sub != null ? "vtt" : null, // hopes n dreams
        dub: type == "dub",
        customHeaders: {
          "Referer": "https://vidtube.site/",
          "Origin": "https://vidtube.site",
        });

    return [videStream];
  }
}
