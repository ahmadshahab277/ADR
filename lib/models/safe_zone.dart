/// Safe Zone Model
/// OFFLINE SAFE-ZONE MODULE: Represents a safe location (hospital, shelter, mosque, school)
class SafeZone {
  final String id;
  final String name;
  final String type; // Hospital, Shelter, Mosque, School
  final double latitude;
  final double longitude;
  final String? address;
  final String? phone;
  final String source; // 'OSM' or 'Offline'
  double? distance; // Calculated distance in kilometers

  SafeZone({
    required this.id,
    required this.name,
    required this.type,
    required this.latitude,
    required this.longitude,
    this.address,
    this.phone,
    required this.source,
    this.distance,
  });

  /// Create from JSON
  factory SafeZone.fromJson(Map<String, dynamic> json) {
    return SafeZone(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      source: json['source'] as String? ?? 'Offline',
      distance: json['distance'] != null ? (json['distance'] as num).toDouble() : null,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'phone': phone,
      'source': source,
      'distance': distance,
    };
  }

  /// Get type icon
  String get typeIcon {
    switch (type.toLowerCase()) {
      case 'hospital':
        return '🏥';
      case 'shelter':
        return '🏠';
      case 'mosque':
        return '🕌';
      case 'school':
        return '🏫';
      default:
        return '📍';
    }
  }

  /// Get type color
  String get typeColor {
    switch (type.toLowerCase()) {
      case 'hospital':
        return 'blue';
      case 'shelter':
        return 'green';
      case 'mosque':
        return 'orange';
      case 'school':
        return 'purple';
      default:
        return 'grey';
    }
  }
}

