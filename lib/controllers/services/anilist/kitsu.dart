import 'dart:convert';
import 'package:anymex/controllers/network/network_manager.dart';
import 'package:anymex/utils/logger.dart';

import 'package:anymex/database/isar_models/episode.dart';
import 'package:flutter/material.dart';

class Kitsu {
  static String _normalizeEpisodeKey(dynamic value) {
    final trimmed = value?.toString().trim() ?? '';
    final parsed = double.tryParse(trimmed);
    if (parsed != null && parsed == parsed.toInt()) {
      return parsed.toInt().toString();
    }
    return trimmed;
  }

  static Future<List<Episode>> fetchKitsuEpisodes(
      String id, List<Episode> episodes) async {
    final query = '''
    query {
      lookupMapping(externalId: $id, externalSite: ANILIST_ANIME) {
        __typename
        ... on Anime {
          id
          episodes(first: 2000) {
            nodes {
              number
              titles {
                canonicalLocale
              }
              description
              thumbnail {
                original {
                  url
                }
              }
            }
          }
        }
      }
    }
    ''';

    final result = (await fetchFromKitsu(query));
    if (result == null) {
      Logger.i("Yeah so it didnt really go well, not found on kitsu as well");
      return episodes;
    }
    final kitsuEpisodes = result['data']['episodes']['nodes'];
    final kitsuByNumber = <String, Map<String, dynamic>>{};
    if (kitsuEpisodes is List) {
      for (final node in kitsuEpisodes) {
        if (node is! Map) continue;
        final map = Map<String, dynamic>.from(node);
        final key = _normalizeEpisodeKey(map['number']);
        if (key.isNotEmpty) kitsuByNumber[key] = map;
      }
    }

    for (final episode in episodes) {
      final kitsuEpisode = kitsuByNumber[_normalizeEpisodeKey(episode.number)];
      if (kitsuEpisode == null) continue;
      // Extension metadata takes priority; only fill missing fields.
      if (episode.title?.trim().isEmpty ?? true) {
        episode.title =
            kitsuEpisode['titles']?['canonicalLocale'] ?? episode.title;
      }
      if (episode.thumbnail?.trim().isEmpty ?? true) {
        episode.thumbnail =
            kitsuEpisode['thumbnail']?['original']?['url'] ?? episode.thumbnail;
      }
      if (episode.desc?.trim().isEmpty ?? true) {
        episode.desc = kitsuEpisode['description'] ?? episode.desc;
      }
    }
    return episodes;
  }

  static Future<dynamic> fetchFromKitsu(String query) async {
    final headers = {
      "Content-Type": "application/json",
      "Accept": "application/json",
    };

    try {
      final response = await NetworkManager.instance.compatibleClient.post(
        Uri.parse('https://kitsu.io/api/graphql'),
        headers: headers,
        body: jsonEncode({"query": query}),
      );
      final json = jsonDecode(response.body);
      return json;
    } catch (e) {
      debugPrint("Error fetching Kitsu data: $e");
      return null;
    }
  }
}
