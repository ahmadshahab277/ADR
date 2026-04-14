import 'dart:convert';

import 'package:http/http.dart' as http;

/// Free public news source for disaster/humanitarian updates.
/// Uses GDACS + Google News RSS (Pakistan-focused, no API key).
class NewsService {
  static const String _gdacsUrl =
      'https://www.gdacs.org/gdacsapi/api/events/geteventlist/SEARCH';
  static const String _pkGoogleNewsRss =
      'https://news.google.com/rss/search?q=Pakistan%20(earthquake%20OR%20flood%20OR%20fire%20OR%20blast%20OR%20bomb%20OR%20pandemic%20OR%20epidemic%20OR%20outbreak%20OR%20landslide%20OR%20storm)&hl=en-PK&gl=PK&ceid=PK:en';
  static const Duration _requestTimeout = Duration(seconds: 5);
  static const Duration _cacheTtl = Duration(minutes: 10);

  static List<Map<String, String>>? _cache;
  static DateTime? _cacheTime;

  Future<List<Map<String, String>>> fetchDailyUpdates({
    int limit = 6,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _isCacheValid()) {
      return _cache!.take(limit).toList();
    }

    final results = <Map<String, String>>[];

    final responses = await Future.wait<List<Map<String, String>>>([
      _safeFetch(_fetchGdacsEvents),
      _safeFetch(_fetchPakistanGoogleNews),
    ]);
    for (final chunk in responses) {
      results.addAll(chunk);
    }

    final pakistanOnly = results.where((u) {
      final haystack = '${u['title'] ?? ''} ${u['location'] ?? ''}'.toLowerCase();
      return haystack.contains('pakistan') ||
          haystack.contains('karachi') ||
          haystack.contains('lahore') ||
          haystack.contains('islamabad') ||
          haystack.contains('peshawar') ||
          haystack.contains('quetta') ||
          haystack.contains('faisalabad') ||
          haystack.contains('rawalpindi');
    }).toList();

    final seen = <String>{};
    final deduped = <Map<String, String>>[];
    for (final item in pakistanOnly) {
      final key = (item['title'] ?? '').trim().toLowerCase();
      if (key.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      deduped.add(item);
    }

    // If Pakistan-only filtering becomes too strict, keep global items as backup.
    if (deduped.length < limit) {
      for (final item in results) {
        final key = (item['title'] ?? '').trim().toLowerCase();
        if (key.isEmpty || seen.contains(key)) continue;
        seen.add(key);
        deduped.add(item);
        if (deduped.length >= limit) break;
      }
    }

    if (deduped.length < limit) {
      for (final item in _fallbackUpdates()) {
        final key = (item['title'] ?? '').trim().toLowerCase();
        if (seen.contains(key)) continue;
        seen.add(key);
        deduped.add(item);
        if (deduped.length >= limit) break;
      }
    }

    if (deduped.isEmpty) {
      final fallback = _fallbackUpdates().take(limit).toList();
      _setCache(fallback);
      return fallback;
    }

    final finalList = deduped.take(limit).toList();
    _setCache(finalList);
    return finalList;
  }

  Future<List<Map<String, String>>> _fetchGdacsEvents() async {
    final uri = Uri.parse(_gdacsUrl);
    final response = await http.get(uri).timeout(_requestTimeout);
    if (response.statusCode != 200) return [];

    final decoded = json.decode(response.body) as Map<String, dynamic>;
    final data = (decoded['features'] as List<dynamic>? ?? <dynamic>[]);
    final updates = <Map<String, String>>[];

    for (final item in data) {
      final props =
          ((item as Map<String, dynamic>)['properties'] as Map<String, dynamic>?);
      if (props == null) continue;

      final title =
          ((props['name'] as String?) ?? (props['eventname'] as String?) ?? '').trim();
      if (title.isEmpty) continue;

      final countryName = ((props['country'] as String?) ?? 'Global').trim();
      final createdRaw =
          ((props['fromdate'] as String?) ?? (props['datemodified'] as String?) ?? '');
      final severity = ((props['alertlevel'] as String?) ?? 'Green').trim();
      final sourceUrl =
          (((props['url'] as Map<String, dynamic>?)?['report'] as String?) ?? '')
              .trim();

      updates.add({
        'title': title,
        'location': countryName,
        'time': _formatDate(createdRaw),
        'source': 'GDACS',
        'severity': severity,
        'sourceUrl': sourceUrl,
        'type': ((props['eventtype'] as String?) ?? '').trim(),
      });
    }

    return updates;
  }

  Future<List<Map<String, String>>> _fetchPakistanGoogleNews() async {
    final uri = Uri.parse(_pkGoogleNewsRss);
    final response = await http.get(uri).timeout(_requestTimeout);
    if (response.statusCode != 200) return [];

    final xml = response.body;
    final itemRegex = RegExp(r'<item>([\s\S]*?)</item>', multiLine: true);
    final titleRegex = RegExp(r'<title><!\\[CDATA\\[(.*?)\\]\\]></title>|<title>(.*?)</title>');
    final linkRegex = RegExp(r'<link>(.*?)</link>');
    final dateRegex = RegExp(r'<pubDate>(.*?)</pubDate>');
    final sourceRegex = RegExp(
      r'<source[^>]*><!\\[CDATA\\[(.*?)\\]\\]></source>|<source[^>]*>(.*?)</source>',
    );

    final updates = <Map<String, String>>[];
    for (final m in itemRegex.allMatches(xml)) {
      final block = m.group(1) ?? '';
      final titleMatch = titleRegex.firstMatch(block);
      final rawTitle = (titleMatch?.group(1) ?? titleMatch?.group(2) ?? '').trim();
      if (rawTitle.isEmpty) continue;

      final title = rawTitle.split(' - ').first.trim();
      final link = (linkRegex.firstMatch(block)?.group(1) ?? '').trim();
      final pubDate = (dateRegex.firstMatch(block)?.group(1) ?? '').trim();
      final source = (sourceRegex.firstMatch(block)?.group(1) ??
              sourceRegex.firstMatch(block)?.group(2) ??
              'Google News')
          .trim();

      updates.add({
        'title': title,
        'location': _extractPakistanLocation(title),
        'time': _formatRssDate(pubDate),
        'source': source,
        'severity': _severityFromTitle(title),
        'sourceUrl': link,
        'type': _typeFromTitle(title),
      });
    }

    return updates;
  }

  String _extractPakistanLocation(String title) {
    final t = title.toLowerCase();
    if (t.contains('karachi')) return 'Karachi, Pakistan';
    if (t.contains('lahore')) return 'Lahore, Pakistan';
    if (t.contains('islamabad')) return 'Islamabad, Pakistan';
    if (t.contains('peshawar')) return 'Peshawar, Pakistan';
    if (t.contains('quetta')) return 'Quetta, Pakistan';
    if (t.contains('faisalabad')) return 'Faisalabad, Pakistan';
    return 'Pakistan';
  }

  String _typeFromTitle(String title) {
    final t = title.toLowerCase();
    if (t.contains('earthquake')) return 'EQ';
    if (t.contains('flood') || t.contains('rain') || t.contains('storm')) return 'FL';
    if (t.contains('fire') || t.contains('explosion') || t.contains('blast') || t.contains('bomb')) {
      return 'FR';
    }
    if (t.contains('pandemic') || t.contains('epidemic') || t.contains('outbreak')) return 'EP';
    return 'IN';
  }

  String _severityFromTitle(String title) {
    final t = title.toLowerCase();
    if (t.contains('major') || t.contains('severe') || t.contains('deadly') || t.contains('killed')) {
      return 'Red';
    }
    if (t.contains('blast') || t.contains('bomb') || t.contains('earthquake') || t.contains('flood')) {
      return 'Orange';
    }
    if (t.contains('warning') || t.contains('advisory') || t.contains('rain')) {
      return 'Yellow';
    }
    return 'Green';
  }

  String _formatRssDate(String dateRaw) {
    if (dateRaw.isEmpty) return 'Recent';
    try {
      final date = DateTime.parse(dateRaw).toLocal();
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} hours ago';
      if (diff.inDays < 7) return '${diff.inDays} days ago';
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'Recent';
    }
  }

  List<Map<String, String>> _fallbackUpdates() {
    return const [
      {
        'title': 'Heavy rains cause urban flooding in Karachi',
        'location': 'Karachi, Sindh',
        'time': 'Today',
        'source': 'Local update',
        'severity': 'Orange',
        'sourceUrl': '',
        'type': 'FL',
      },
      {
        'title': 'Landslide blocks road near Murree',
        'location': 'Murree, Punjab',
        'time': 'Today',
        'source': 'Local update',
        'severity': 'Yellow',
        'sourceUrl': '',
        'type': 'LS',
      },
      {
        'title': 'Heatwave advisory issued for South Punjab',
        'location': 'Multan, Bahawalpur, DG Khan',
        'time': 'Today',
        'source': 'Local update',
        'severity': 'Orange',
        'sourceUrl': '',
        'type': 'HW',
      },
      {
        'title': 'Earthquake tremors reported in northern Pakistan',
        'location': 'Islamabad, Pakistan',
        'time': 'Today',
        'source': 'Local update',
        'severity': 'Orange',
        'sourceUrl': '',
        'type': 'EQ',
      },
      {
        'title': 'Health advisory issued for viral outbreak in Pakistan',
        'location': 'Pakistan',
        'time': 'Today',
        'source': 'Local update',
        'severity': 'Yellow',
        'sourceUrl': '',
        'type': 'EP',
      },
    ];
  }

  String _formatDate(String iso) {
    if (iso.isEmpty) return 'Recent';
    try {
      final created = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      final diff = now.difference(created);
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} hours ago';
      if (diff.inDays < 7) return '${diff.inDays} days ago';
      return '${created.day}/${created.month}/${created.year}';
    } catch (_) {
      return 'Recent';
    }
  }

  Future<List<Map<String, String>>> _safeFetch(
    Future<List<Map<String, String>>> Function() loader,
  ) async {
    try {
      return await loader();
    } catch (_) {
      return [];
    }
  }

  bool _isCacheValid() {
    if (_cache == null || _cacheTime == null) return false;
    return DateTime.now().difference(_cacheTime!) <= _cacheTtl;
  }

  void _setCache(List<Map<String, String>> data) {
    _cache = List<Map<String, String>>.from(data);
    _cacheTime = DateTime.now();
  }
}
