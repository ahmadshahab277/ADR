import 'dart:convert';
import 'package:http/http.dart' as http;

/// OpenStreetMap Service
/// OFFLINE SAFE-ZONE MODULE: Fetches safe zones from OSM using Overpass API
/// Only works when internet is available
class OSMService {
  /// Overpass API endpoint
  static const String overpassApiUrl = 'https://overpass-api.de/api/interpreter';

  /// Fetch nearby safe zones from OSM
  /// OFFLINE SAFE-ZONE MODULE: Queries hospitals, shelters, mosques, schools
  Future<List<Map<String, dynamic>>> fetchNearbySafeZones({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    try {
      // Overpass QL query to find hospitals, shelters, mosques, and schools
      final query = '''
[out:json][timeout:25];
(
  node["amenity"="hospital"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  node["amenity"="clinic"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  node["amenity"="shelter"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  node["amenity"="place_of_worship"]["religion"="muslim"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  node["amenity"="school"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["amenity"="hospital"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["amenity"="clinic"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["amenity"="shelter"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["amenity"="place_of_worship"]["religion"="muslim"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["amenity"="school"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
);
out center;
''';

      final response = await http.post(
        Uri.parse(overpassApiUrl),
        body: query,
        headers: {'Content-Type': 'text/plain'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final elements = data['elements'] as List<dynamic>? ?? [];

        final safeZones = <Map<String, dynamic>>[];

        for (final element in elements) {
          final elem = element as Map<String, dynamic>;
          final tags = elem['tags'] as Map<String, dynamic>? ?? {};
          final lat = elem['center'] != null
              ? (elem['center'] as Map<String, dynamic>)['lat'] as num
              : elem['lat'] as num?;
          final lon = elem['center'] != null
              ? (elem['center'] as Map<String, dynamic>)['lon'] as num
              : elem['lon'] as num?;

          if (lat == null || lon == null) continue;

          // Determine type
          String zoneType = 'Shelter';
          if (tags['amenity'] == 'hospital' || tags['amenity'] == 'clinic') {
            zoneType = 'Hospital';
          } else if (tags['amenity'] == 'shelter') {
            zoneType = 'Shelter';
          } else if (tags['amenity'] == 'place_of_worship') {
            zoneType = 'Mosque';
          } else if (tags['amenity'] == 'school') {
            zoneType = 'School';
          }

          final name = tags['name'] as String? ?? 
                      tags['name:en'] as String? ?? 
                      'Unnamed $zoneType';

          safeZones.add({
            'id': 'osm_${elem['id']}',
            'name': name,
            'type': zoneType,
            'latitude': lat.toDouble(),
            'longitude': lon.toDouble(),
            'address': tags['addr:full'] as String? ?? 
                       '${tags['addr:street'] ?? ''} ${tags['addr:city'] ?? ''}'.trim(),
            'phone': tags['phone'] as String?,
            'source': 'OSM',
          });
        }

        return safeZones;
      } else {
        return [];
      }
    } catch (e) {
      // Return empty list on error - will fallback to offline data
      return [];
    }
  }
}

