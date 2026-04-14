import 'dart:convert';
import 'package:flutter/services.dart';

/// Mobile-first offline map helper for Faisalabad tile bundle.
class OfflineMapService {
  static const String offlineTilePrefix = 'assets/offline_tiles/faisalabad/';

  // Faisalabad center (used when using offline bundle).
  static const double faisalabadLat = 31.4504;
  static const double faisalabadLng = 73.1350;

  static bool? _hasOfflineTilesCache;

  /// Returns true when packaged Faisalabad tiles are available in assets.
  Future<bool> hasFaisalabadOfflineTiles() async {
    if (_hasOfflineTilesCache != null) return _hasOfflineTilesCache!;

    try {
      final manifestJson = await rootBundle.loadString('AssetManifest.json');
      final manifest = json.decode(manifestJson) as Map<String, dynamic>;
      _hasOfflineTilesCache =
          manifest.keys.any((key) => key.startsWith(offlineTilePrefix));
      return _hasOfflineTilesCache!;
    } catch (_) {
      _hasOfflineTilesCache = false;
      return false;
    }
  }
}
