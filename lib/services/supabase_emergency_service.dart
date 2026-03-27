/// MODULE 2: Supabase Emergency Service
/// 
/// Handles all emergency-related database operations with Supabase.
/// Provides fallback to local storage when Supabase is unavailable.
/// Includes real-time subscription support.
library;

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

/// Emergency service using Supabase database
/// Falls back to local storage if Supabase is unavailable
class SupabaseEmergencyService {
  final StorageService _storageService = StorageService();
  
  /// Create new emergency
  /// MODULE 2: Saves to Supabase, queues locally if offline
  Future<Map<String, dynamic>> createEmergency({
    required String userId,
    required String emergencyType,
    required double latitude,
    required double longitude,
    String? message,
    String? priority,
  }) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        // Convert status to Supabase format
        final supabaseStatus = _convertStatusToSupabase('pending');
        
        final response = await SupabaseService.client!
            .from('emergencies')
            .insert({
              'user_id': userId,
              'emergency_type': emergencyType,
              'latitude': latitude,
              'longitude': longitude,
              'description': message ?? '',
              'priority': priority ?? 'Medium',
              'status': supabaseStatus,
            })
            .select()
            .single();
        
        final emergency = Map<String, dynamic>.from(response);
        
        // Convert Supabase format to app format
        return {
          'success': true,
          'emergency': _convertSupabaseEmergency(emergency),
          'source': 'supabase',
        };
      } catch (e) {
        if (kDebugMode) {
          print('❌ Supabase create emergency error: $e');
          print('   Error type: ${e.runtimeType}');
          if (e.toString().contains('row-level security')) {
            print('   ⚠️ RLS Policy Error: User may not have permission to create emergencies.');
            print('   💡 Check: 1) User is authenticated 2) RLS policies allow INSERT');
          }
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage (offline mode)
    final emergencyId = DateTime.now().millisecondsSinceEpoch.toString();
    final success = await _storageService.saveEmergency(
      emergencyId: emergencyId,
      userId: userId,
      emergencyType: emergencyType,
      latitude: latitude,
      longitude: longitude,
      message: message,
      priority: priority,
    );
    
    if (success) {
      final emergency = await _storageService.getEmergencyById(emergencyId);
      if (emergency != null) {
        return {
          'success': true,
          'emergency': emergency,
          'source': 'local',
        };
      }
    }
    
    return {
      'success': false,
      'error': 'Failed to create emergency',
    };
  }
  
  /// Get all emergencies (for Response Team)
  /// MODULE 2: Fetches from Supabase, falls back to local storage
  Future<List<Map<String, dynamic>>> getAllEmergencies() async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        // Check if user is authenticated
        final user = SupabaseService.currentUser;
        if (user == null) {
          if (kDebugMode) {
            print('⚠️ Response Team: Not authenticated. Cannot fetch emergencies from Supabase.');
          }
          // Fall through to local storage fallback
        } else {
          if (kDebugMode) {
            print('✅ Response Team: Fetching emergencies from Supabase (User ID: ${user.id})');
          }
          
          final response = await SupabaseService.client!
              .from('emergencies')
              .select()
              .order('created_at', ascending: false);
          
          final emergencies = response as List<dynamic>;
          final converted = emergencies
              .map((e) => _convertSupabaseEmergency(e as Map<String, dynamic>))
              .toList();
          
          if (kDebugMode) {
            print('✅ Response Team: Fetched ${converted.length} emergencies from Supabase');
          }
          
          return converted;
        }
      } catch (e) {
        if (kDebugMode) {
          print('❌ Supabase get emergencies error: $e');
          print('   Error type: ${e.runtimeType}');
          if (e.toString().contains('row-level security')) {
            print('   ⚠️ RLS Policy Error: Response team may not have permission to view emergencies.');
            print('   💡 Check: 1) User is authenticated 2) User role is "response_team" 3) RLS policies are correct');
          }
        }
        // Fall through to local storage fallback
      }
    } else {
      if (kDebugMode) {
        print('⚠️ Supabase not available. Using local storage fallback.');
      }
    }
    
    // Fallback to local storage
    final localEmergencies = await _storageService.getAllEmergencies();
    if (kDebugMode) {
      print('📦 Using local storage: ${localEmergencies.length} emergencies');
    }
    return localEmergencies;
  }
  
  /// Get emergencies by user ID
  /// MODULE 2: Fetches from Supabase, falls back to local storage
  Future<List<Map<String, dynamic>>> getUserEmergencies(String userId) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        final response = await SupabaseService.client!
            .from('emergencies')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false);
        
        final emergencies = response as List<dynamic>;
        return emergencies
            .map((e) => _convertSupabaseEmergency(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        if (kDebugMode) {
          print('Supabase get user emergencies error: $e');
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage
    return await _storageService.getEmergenciesByUserId(userId);
  }
  
  /// Get latest emergency for user
  /// MODULE 2: Fetches from Supabase, falls back to local storage
  Future<Map<String, dynamic>?> getLatestEmergencyForUser(String userId) async {
    final emergencies = await getUserEmergencies(userId);
    if (emergencies.isEmpty) return null;
    return emergencies.first;
  }
  
  /// Update emergency status
  /// MODULE 2: Updates in Supabase, falls back to local storage
  Future<bool> updateEmergencyStatus({
    required String emergencyId,
    required String status,
    String? responseTeamId,
    int? etaMinutes,
  }) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        // Convert status to Supabase format
        final supabaseStatus = _convertStatusToSupabase(status);
        
        final updateData = <String, dynamic>{
          'status': supabaseStatus,
        };
        
        if (responseTeamId != null) {
          updateData['response_team_id'] = responseTeamId;
        }
        
        if (etaMinutes != null) {
          updateData['eta_minutes'] = etaMinutes;
        }
        
        // Check if emergencyId is a UUID (Supabase format) or timestamp (local format)
        final isUUID = _isUUID(emergencyId);
        
        if (isUUID) {
          // Supabase ID - use directly
          await SupabaseService.client!
              .from('emergencies')
              .update(updateData)
              .eq('id', emergencyId);
        } else {
          // Local timestamp ID - try to find by user_id and created_at
          // This is a fallback for emergencies created offline
          if (kDebugMode) {
            print('⚠️ Emergency ID is not a UUID. This might be a local emergency.');
          }
          // For now, fall through to local storage
          throw Exception('Emergency ID is not a valid UUID');
        }
        
        return true;
      } catch (e) {
        if (kDebugMode) {
          print('❌ Supabase update emergency error: $e');
          print('   Emergency ID: $emergencyId');
          print('   Error type: ${e.runtimeType}');
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage
    final success = await _storageService.updateEmergencyStatus(
      emergencyId: emergencyId,
      status: status,
    );
    
    if (success && etaMinutes != null) {
      await _storageService.updateEmergencyETA(
        emergencyId: emergencyId,
        etaMinutes: etaMinutes,
      );
    }
    
    return success;
  }
  
  /// Check if string is a valid UUID
  bool _isUUID(String id) {
    final uuidRegex = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false,
    );
    return uuidRegex.hasMatch(id);
  }
  
  /// Convert app status format to Supabase format
  String _convertStatusToSupabase(String appStatus) {
    switch (appStatus.toLowerCase()) {
      case 'sent':
      case 'pending':
        return 'pending';
      case 'accepted':
        return 'accepted';
      case 'on the way':
      case 'ontheway':
        return 'on_the_way';
      case 'resolved':
        return 'resolved';
      case 'cancelled':
        return 'cancelled';
      default:
        return appStatus.toLowerCase();
    }
  }
  
  /// Subscribe to real-time emergency updates
  /// MODULE 2: Uses Supabase Realtime
  RealtimeChannel? subscribeToEmergencies({
    required Function(Map<String, dynamic>) onInsert,
    required Function(Map<String, dynamic>) onUpdate,
    required Function(Map<String, dynamic>) onDelete,
  }) {
    if (!SupabaseService.isAvailable) {
      return null;
    }
    
    try {
      final channel = SupabaseService.client!
          .channel('emergencies')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'emergencies',
            callback: (payload) {
              final emergency = _convertSupabaseEmergency(
                payload.newRecord,
              );
              onInsert(emergency);
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'emergencies',
            callback: (payload) {
              final emergency = _convertSupabaseEmergency(
                payload.newRecord,
              );
              onUpdate(emergency);
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: 'emergencies',
            callback: (payload) {
              final emergency = _convertSupabaseEmergency(
                payload.oldRecord,
              );
              onDelete(emergency);
            },
          )
          .subscribe();
      
      return channel;
    } catch (e) {
      if (kDebugMode) {
        print('Supabase realtime subscription error: $e');
      }
      return null;
    }
  }
  
  /// Subscribe to real-time updates for a specific emergency
  /// MODULE 2: Uses Supabase Realtime
  RealtimeChannel? subscribeToEmergency({
    required String emergencyId,
    required Function(Map<String, dynamic>) onUpdate,
  }) {
    if (!SupabaseService.isAvailable) {
      return null;
    }
    
    try {
      final channel = SupabaseService.client!
          .channel('emergency_$emergencyId')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'emergencies',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id',
              value: emergencyId,
            ),
            callback: (payload) {
              final emergency = _convertSupabaseEmergency(
                payload.newRecord,
              );
              onUpdate(emergency);
            },
          )
          .subscribe();
      
      return channel;
    } catch (e) {
      if (kDebugMode) {
        print('Supabase realtime subscription error: $e');
      }
      return null;
    }
  }
  
  /// Convert Supabase emergency format to app format
  Map<String, dynamic> _convertSupabaseEmergency(Map<String, dynamic> supabaseEmergency) {
    return {
      'id': supabaseEmergency['id'] as String,
      'userId': supabaseEmergency['user_id'] as String,
      'type': supabaseEmergency['emergency_type'] as String,
      'latitude': (supabaseEmergency['latitude'] as num).toDouble(),
      'longitude': (supabaseEmergency['longitude'] as num).toDouble(),
      'message': supabaseEmergency['description'] as String? ?? '',
      'priority': supabaseEmergency['priority'] as String? ?? 'Medium',
      'status': _convertStatus(supabaseEmergency['status'] as String? ?? 'pending'),
      'createdAt': supabaseEmergency['created_at'] as String,
      'updatedAt': supabaseEmergency['updated_at'] as String,
      'etaMinutes': supabaseEmergency['eta_minutes'] as int?,
      'responseTeamId': supabaseEmergency['response_team_id'] as String?,
      'chatHistory': [], // Will be loaded separately if needed
      'statusHistory': [
        {
          'status': _convertStatus(supabaseEmergency['status'] as String? ?? 'pending'),
          'timestamp': supabaseEmergency['created_at'] as String,
        }
      ],
    };
  }
  
  /// Convert Supabase status to app status format
  String _convertStatus(String supabaseStatus) {
    switch (supabaseStatus) {
      case 'pending':
        return 'Sent';
      case 'accepted':
        return 'Accepted';
      case 'on_the_way':
        return 'On the Way';
      case 'resolved':
        return 'Resolved';
      case 'cancelled':
        return 'Cancelled';
      default:
        return supabaseStatus;
    }
  }
}

