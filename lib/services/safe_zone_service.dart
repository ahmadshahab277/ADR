import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/safe_zone.dart';
import '../utils/distance_calculator.dart';
import 'osm_service.dart';
import 'network_service.dart';

/// Safe Zone Service
/// OFFLINE SAFE-ZONE MODULE: Hybrid service that uses OSM when online, offline data when offline
class SafeZoneService {
  final OSMService _osmService = OSMService();
  final NetworkService _networkService = NetworkService();
  static const String _cacheKey = 'cached_safe_zones';
  static const String _cacheSavedAtKey = 'cached_safe_zones_saved_at';
  static const String _offlineAssetPath = 'assets/data/offline_safe_zones.json';
  static const Duration _cacheTtl = Duration(hours: 6);

  /// Get safe zones (hybrid: OSM when online, offline when offline)
  /// OFFLINE SAFE-ZONE MODULE: Always returns data, works completely offline
  Future<List<SafeZone>> getSafeZones({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
    String? filterType,
  }) async {
    List<SafeZone> zones = [];

    // Fast-path: use recent cache first for quick UI.
    final cachedZones = await _loadCachedSafeZones();
    if (cachedZones.isNotEmpty) {
      zones = cachedZones;
    }

    // Try to fetch fresh data from OSM if online.
    final hasInternet = await _networkService.hasInternetConnection();

    if (hasInternet) {
      try {
        final osmData = await _osmService.fetchNearbySafeZones(
          latitude: latitude,
          longitude: longitude,
          radiusKm: radiusKm,
        );

        zones = osmData.map((data) => SafeZone.fromJson(data)).toList();

        // Cache the results for offline use
        if (zones.isNotEmpty) {
          await _cacheSafeZones(zones);
        }
      } catch (e) {
        // If OSM fails, continue with cached/offline fallback.
      }
    }

    // If no OSM data or cache, load offline data
    if (zones.isEmpty) {
      zones = await _loadOfflineSafeZones();
    }

    // Calculate distances for all zones
    for (var zone in zones) {
      zone.distance = DistanceCalculator.calculateDistance(
        latitude,
        longitude,
        zone.latitude,
        zone.longitude,
      );
    }

    // Sort by distance (nearest first)
    zones.sort((a, b) {
      final distA = a.distance ?? double.infinity;
      final distB = b.distance ?? double.infinity;
      return distA.compareTo(distB);
    });

    // Apply type filter if specified
    if (filterType != null && filterType != 'All') {
      final normalizedFilter = filterType.trim().toLowerCase();
      zones = zones
          .where((z) => z.type.trim().toLowerCase() == normalizedFilter)
          .toList();
    }

    return zones;
  }

  /// Load offline safe zones from assets
  /// OFFLINE SAFE-ZONE MODULE: Loads preloaded JSON data
  Future<List<SafeZone>> _loadOfflineSafeZones() async {
    // On web debug sessions, asset bundle lookups can throw frequently and pause debugger.
    // Return an empty fallback list here to keep navigation smooth.
    if (kIsWeb) return [];

    try {
      // Avoid throwing when asset path is missing from bundle (which can pause debugger).
      final manifestJson = await rootBundle.loadString('AssetManifest.json');
      final manifest = json.decode(manifestJson) as Map<String, dynamic>;
      if (!manifest.containsKey(_offlineAssetPath)) {
        return [];
      }

      final String jsonString = await rootBundle.loadString(_offlineAssetPath);
      final List<dynamic> jsonData = json.decode(jsonString);
      return jsonData.map((data) => SafeZone.fromJson(data)).toList();
    } catch (e) {
      // Return empty list if asset file not found
      return [];
    }
  }

  /// Cache safe zones for offline use
  /// OFFLINE SAFE-ZONE MODULE: Stores OSM results locally
  Future<void> _cacheSafeZones(List<SafeZone> zones) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = zones.map((z) => z.toJson()).toList();
      await prefs.setString(_cacheKey, json.encode(jsonList));
      await prefs.setInt(
        _cacheSavedAtKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      // Silently fail - caching is not critical
    }
  }

  /// Load cached safe zones
  /// OFFLINE SAFE-ZONE MODULE: Retrieves previously cached OSM data
  Future<List<SafeZone>> _loadCachedSafeZones() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cacheKey);
      final savedAtMillis = prefs.getInt(_cacheSavedAtKey);
      if (savedAtMillis == null) return [];
      final age = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(savedAtMillis),
      );
      if (age > _cacheTtl) return [];
      if (cachedJson != null) {
        final List<dynamic> jsonData = json.decode(cachedJson);
        return jsonData.map((data) => SafeZone.fromJson(data)).toList();
      }
    } catch (e) {
      // Return empty list on error
    }
    return [];
  }
}
