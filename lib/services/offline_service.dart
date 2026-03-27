import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// NEW FEATURE: Offline Service
/// Handles offline mode - saves emergencies locally when offline
/// Auto-sends when app resumes (simulation)
class OfflineService {
  static const String _keyOfflineEmergencies = 'offline_emergencies';
  static const String _keyIsOffline = 'is_offline';

  /// Check if device is offline (simulated)
  Future<bool> isOffline() async {
    // NEW FEATURE: Simulate offline check
    // In real app, this would check connectivity
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsOffline) ?? false;
  }

  /// Set offline mode (for testing)
  Future<void> setOfflineMode(bool isOffline) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsOffline, isOffline);
  }

  /// Save emergency to offline queue
  Future<bool> saveOfflineEmergency(Map<String, dynamic> emergency) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final offlineEmergenciesJson = prefs.getString(_keyOfflineEmergencies) ?? '[]';
      final offlineEmergencies = List<Map<String, dynamic>>.from(
        json.decode(offlineEmergenciesJson)
      );
      
      offlineEmergencies.add({
        ...emergency,
        'savedOfflineAt': DateTime.now().toIso8601String(),
      });
      
      await prefs.setString(_keyOfflineEmergencies, json.encode(offlineEmergencies));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get offline emergencies
  Future<List<Map<String, dynamic>>> getOfflineEmergencies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final offlineEmergenciesJson = prefs.getString(_keyOfflineEmergencies) ?? '[]';
      return List<Map<String, dynamic>>.from(json.decode(offlineEmergenciesJson));
    } catch (e) {
      return [];
    }
  }

  /// Clear offline emergencies (after sending)
  Future<void> clearOfflineEmergencies() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyOfflineEmergencies);
  }

  /// Process offline emergencies (simulate auto-send)
  Future<int> processOfflineEmergencies() async {
    final offlineEmergencies = await getOfflineEmergencies();
    if (offlineEmergencies.isEmpty) return 0;

    // NEW FEATURE: Simulate sending offline emergencies
    // In real app, this would send to server
    await clearOfflineEmergencies();
    return offlineEmergencies.length;
  }
}











