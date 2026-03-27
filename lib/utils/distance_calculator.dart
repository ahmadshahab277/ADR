import 'dart:math';

/// Distance Calculator Utility
/// OFFLINE SAFE-ZONE MODULE: Calculates distance using Haversine formula
/// Works completely offline - no API calls required
class DistanceCalculator {
  /// Earth's radius in kilometers
  static const double earthRadiusKm = 6371.0;

  /// Calculate distance between two points using Haversine formula
  /// Returns distance in kilometers
  /// OFFLINE SAFE-ZONE MODULE: Pure mathematical calculation, no internet needed
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    // Convert degrees to radians
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);

    // Haversine formula
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distance = earthRadiusKm * c;

    return distance;
  }

  /// Convert degrees to radians
  static double _degreesToRadians(double degrees) {
    return degrees * (pi / 180.0);
  }

  /// Format distance for display
  /// Returns formatted string (e.g., "2.5 km" or "450 m")
  static String formatDistance(double distanceKm) {
    if (distanceKm < 1.0) {
      // Less than 1 km, show in meters
      final meters = (distanceKm * 1000).round();
      return '$meters m';
    } else {
      // Show in kilometers with 1 decimal place
      return '${distanceKm.toStringAsFixed(1)} km';
    }
  }
}

