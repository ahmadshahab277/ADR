import 'package:flutter/foundation.dart';
// MODULE 2: Supabase emergency service
import '../services/supabase_emergency_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Emergency Provider
/// Manages emergency state and provides real-time updates
/// MODULE 2: Uses Supabase with offline fallback to SharedPreferences
class EmergencyProvider with ChangeNotifier {
  // MODULE 2: Supabase emergency service (handles storage internally)
  final SupabaseEmergencyService _supabaseEmergencyService = SupabaseEmergencyService();
  
  // MODULE 2: Real-time subscription channels
  RealtimeChannel? _emergenciesChannel;
  RealtimeChannel? _userEmergencyChannel;
  
  List<Map<String, dynamic>> _emergencies = [];
  Map<String, dynamic>? _userLatestEmergency;
  bool _isLoading = false;
  bool _isDisposed = false;

  List<Map<String, dynamic>> get emergencies => _emergencies;
  Map<String, dynamic>? get userLatestEmergency => _userLatestEmergency;
  bool get isLoading => _isLoading;

  /// Load all emergencies (for Response Team)
  /// MODULE 2: Fetches from Supabase, falls back to local storage
  Future<void> loadAllEmergencies() async {
    _isLoading = true;
    _safeNotifyListeners();

    try {
      // MODULE 2: Use Supabase emergency service
      _emergencies = await _supabaseEmergencyService.getAllEmergencies();
      // Sort by creation time (newest first)
      _emergencies.sort((a, b) {
        final aTime = DateTime.parse(a['createdAt'] as String);
        final bTime = DateTime.parse(b['createdAt'] as String);
        return bTime.compareTo(aTime);
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error loading emergencies: $e');
      }
    }

    _isLoading = false;
    _safeNotifyListeners();
  }

  /// Load latest emergency for a user
  /// MODULE 2: Fetches from Supabase, falls back to local storage
  Future<void> loadUserLatestEmergency(String userId) async {
    try {
      // MODULE 2: Use Supabase emergency service
      _userLatestEmergency = await _supabaseEmergencyService.getLatestEmergencyForUser(userId);
      _safeNotifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading user emergency: $e');
      }
    }
  }

  /// Add new emergency
  /// MODULE 2: Creates in Supabase, falls back to local storage
  Future<bool> addEmergency({
    required String userId,
    required String emergencyType,
    required double latitude,
    required double longitude,
    String? message,
    String? priority, // NEW FEATURE: Priority level
  }) async {
    try {
      // MODULE 2: Use Supabase emergency service
      final result = await _supabaseEmergencyService.createEmergency(
        userId: userId,
        emergencyType: emergencyType,
        latitude: latitude,
        longitude: longitude,
        message: message,
        priority: priority,
      );

      if (result['success'] == true) {
        // Reload emergencies
        await loadAllEmergencies();
        await loadUserLatestEmergency(userId);
        return true;
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Error adding emergency: $e');
      }
      return false;
    }
  }

  /// Update emergency status
  /// MODULE 2: Updates in Supabase, falls back to local storage
  Future<bool> updateEmergencyStatus({
    required String emergencyId,
    required String status,
    String? responseTeamId,
    int? etaMinutes,
  }) async {
    try {
      // MODULE 2: Use Supabase emergency service
      final success = await _supabaseEmergencyService.updateEmergencyStatus(
        emergencyId: emergencyId,
        status: status,
        responseTeamId: responseTeamId,
        etaMinutes: etaMinutes,
      );

      if (success) {
        // Reload emergencies
        await loadAllEmergencies();
        
        // If this is a user's emergency, reload it
        if (_userLatestEmergency != null && 
            _userLatestEmergency!['id'] == emergencyId) {
          await loadUserLatestEmergency(_userLatestEmergency!['userId'] as String);
        }
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        print('Error updating emergency status: $e');
      }
      return false;
    }
  }

  /// Refresh emergencies (for polling)
  Future<void> refresh() async {
    await loadAllEmergencies();
  }

  /// Refresh user emergency (for polling)
  Future<void> refreshUserEmergency(String userId) async {
    await loadUserLatestEmergency(userId);
  }

  /// NEW FEATURE: Cancel emergency
  /// MODULE 2: Updates in Supabase, falls back to local storage
  Future<bool> cancelEmergency(String emergencyId) async {
    try {
      // MODULE 2: Use Supabase emergency service
      final success = await _supabaseEmergencyService.updateEmergencyStatus(
        emergencyId: emergencyId,
        status: 'cancelled',
      );

      if (success) {
        await loadAllEmergencies();
        if (_userLatestEmergency != null && 
            _userLatestEmergency!['id'] == emergencyId) {
          await loadUserLatestEmergency(_userLatestEmergency!['userId'] as String);
        }
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        print('Error cancelling emergency: $e');
      }
      return false;
    }
  }

  /// NEW FEATURE: Update emergency ETA
  /// MODULE 2: Updates in Supabase, falls back to local storage
  Future<bool> updateEmergencyETA({
    required String emergencyId,
    required int etaMinutes,
  }) async {
    try {
      // MODULE 2: Use Supabase emergency service
      final success = await _supabaseEmergencyService.updateEmergencyStatus(
        emergencyId: emergencyId,
        status: 'on_the_way', // ETA is set when status is "on_the_way"
        etaMinutes: etaMinutes,
      );

      if (success) {
        // Reload emergencies
        await loadAllEmergencies();
        
        // If this is a user's emergency, reload it
        if (_userLatestEmergency != null && 
            _userLatestEmergency!['id'] == emergencyId) {
          await loadUserLatestEmergency(_userLatestEmergency!['userId'] as String);
        }
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        print('Error updating emergency ETA: $e');
      }
      return false;
    }
  }
  
  /// MODULE 2: Subscribe to real-time emergency updates (for Response Team)
  void subscribeToEmergencies() {
    // Unsubscribe from existing channel
    _emergenciesChannel?.unsubscribe();
    
    _emergenciesChannel = _supabaseEmergencyService.subscribeToEmergencies(
      onInsert: (emergency) {
        // New emergency created
        _emergencies.insert(0, emergency);
        _safeNotifyListeners();
      },
      onUpdate: (emergency) {
        // Emergency updated
        final index = _emergencies.indexWhere((e) => e['id'] == emergency['id']);
        if (index != -1) {
          _emergencies[index] = emergency;
        } else {
          _emergencies.insert(0, emergency);
        }
        _safeNotifyListeners();
      },
      onDelete: (emergency) {
        // Emergency deleted
        _emergencies.removeWhere((e) => e['id'] == emergency['id']);
        _safeNotifyListeners();
      },
    );
  }
  
  /// MODULE 2: Subscribe to real-time updates for user's emergency
  void subscribeToUserEmergency(String emergencyId) {
    // Unsubscribe from existing channel
    _userEmergencyChannel?.unsubscribe();
    
    _userEmergencyChannel = _supabaseEmergencyService.subscribeToEmergency(
      emergencyId: emergencyId,
      onUpdate: (emergency) {
        // User's emergency updated
        _userLatestEmergency = emergency;
        _safeNotifyListeners();
      },
    );
  }
  
  /// MODULE 2: Unsubscribe from all real-time channels
  void unsubscribeFromRealtime() {
    try {
      _emergenciesChannel?.unsubscribe();
      _userEmergencyChannel?.unsubscribe();
    } catch (e) {
      if (kDebugMode) {
        print('Error unsubscribing from realtime: $e');
      }
    } finally {
      _emergenciesChannel = null;
      _userEmergencyChannel = null;
    }
  }
  
  @override
  void dispose() {
    _isDisposed = true;
    unsubscribeFromRealtime();
    super.dispose();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }
}

