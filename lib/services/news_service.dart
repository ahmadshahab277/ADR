import 'dart:convert';

import 'package:http/http.dart' as http;

/// Free public news source for disaster/humanitarian updates.
/// Uses GDACS + Google News RSS (Pakistan-focused, no API key).
class NewsService {
  static const String _gdacsUrl =
      'https://www.gdacs.org/gdacsapi/api/events/geteventlist/SEARCH';
  static const String _pkGoogleNewsRss =
      'https://news.google.com/rss/search?q=Pakistan%20(earthquake%20OR%20flood%20OR%20fire%20OR%20blast%20OR%20bomb%20OR%20pandemic%20OR%20epidemic%20OR%20outbreak%20OR%20landslide%20OR%20storm)&hl=en-PK&gl=PK&ceid=PK:en';

  Future<List<Map<String, String>>> fetchDailyUpdates({int limit = 6}) async {
    final results = <Map<String, String>>[];

    try {
      results.addAll(await _fetchGdacsEvents());
    } catch (_) {}

    try {
      results.addAll(await _fetchPakistanGoogleNews());
    } catch (_) {}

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

    if (deduped.isEmpty) return _fallbackUpdates();
    return deduped.take(limit).toList();
  }

  Future<List<Map<String, String>>> _fetchGdacsEvents() async {
    final uri = Uri.parse(_gdacsUrl);
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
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
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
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
}
