/// MODULE 2: Supabase Emergency Ticket Service
/// 
/// Handles emergency ticket operations with Supabase.
/// Emergency tickets are used for chat-based emergency reporting.
/// Provides fallback to local storage when Supabase is unavailable.
library;

import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

/// Emergency ticket service using Supabase database
/// Falls back to local storage if Supabase is unavailable
class SupabaseTicketService {
  final StorageService _storageService = StorageService();
  
  /// Create new emergency ticket
  /// MODULE 2: Saves to Supabase, queues locally if offline
  Future<Map<String, dynamic>> createTicket({
    required String ticketId,
    required String userId,
    required String status,
    required List<Map<String, dynamic>> chatMessages,
    String? emergencyType,
    double? latitude,
    double? longitude,
  }) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        // Check if user already has an active ticket
        final activeTicket = await getActiveTicketForUser(userId);
        if (activeTicket['success'] == true) {
          final existingTicket = activeTicket['ticket'] as Map<String, dynamic>?;
          if (existingTicket != null) {
            final existingStatus = existingTicket['status'] as String? ?? '';
            if (existingStatus != 'Resolved' && existingStatus != 'Cancelled') {
              if (kDebugMode) {
                print('⚠️ User already has an active ticket: ${existingTicket['ticketId']}');
              }
              return {
                'success': false,
                'error': 'User already has an active emergency ticket',
                'existingTicketId': existingTicket['ticketId'],
              };
            }
          }
        }

        // Create ticket in Supabase
        final response = await SupabaseService.client!
            .from('emergency_tickets')
            .insert({
              'ticket_id': ticketId,
              'user_id': userId,
              'status': _convertStatusToSupabase(status),
              'emergency_type': emergencyType,
              'latitude': latitude,
              'longitude': longitude,
              'chat_messages': chatMessages,
            })
            .select()
            .single();
        
        final ticket = Map<String, dynamic>.from(response);
        
        // Also save locally as backup
        await _storageService.saveEmergencyTicket(
          ticketId: ticketId,
          userId: userId,
          status: status,
          chatMessages: chatMessages,
          emergencyType: emergencyType,
          latitude: latitude,
          longitude: longitude,
        );
        
        if (kDebugMode) {
          print('✅ Emergency ticket created in Supabase: $ticketId');
        }
        
        return {
          'success': true,
          'ticket': _convertSupabaseTicket(ticket),
          'source': 'supabase',
        };
      } catch (e) {
        if (kDebugMode) {
          print('❌ Supabase create ticket error: $e');
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage (offline mode)
    final success = await _storageService.saveEmergencyTicket(
      ticketId: ticketId,
      userId: userId,
      status: status,
      chatMessages: chatMessages,
      emergencyType: emergencyType,
      latitude: latitude,
      longitude: longitude,
    );
    
    if (success) {
      final ticket = await _storageService.getEmergencyTicket(ticketId);
      if (ticket != null) {
        if (kDebugMode) {
          print('✅ Emergency ticket saved locally: $ticketId');
        }
        return {
          'success': true,
          'ticket': ticket,
          'source': 'local',
        };
      }
    }
    
    return {
      'success': false,
      'error': 'Failed to create emergency ticket',
    };
  }
  
  /// Get active ticket for user
  /// MODULE 2: Fetches from Supabase, falls back to local storage
  Future<Map<String, dynamic>> getActiveTicketForUser(String userId) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        final response = await SupabaseService.client!
            .from('emergency_tickets')
            .select()
            .eq('user_id', userId)
            .or('status.eq.waiting_for_response,status.eq.responder_connected')
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        
        if (response != null) {
          final ticket = Map<String, dynamic>.from(response);
          return {
            'success': true,
            'ticket': _convertSupabaseTicket(ticket),
            'source': 'supabase',
          };
        }
      } catch (e) {
        if (kDebugMode) {
          print('Supabase get active ticket error: $e');
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage
    final ticket = await _storageService.getActiveEmergencyTicket(userId);
    if (ticket != null) {
      return {
        'success': true,
        'ticket': ticket,
        'source': 'local',
      };
    }
    
    return {
      'success': false,
      'ticket': null,
    };
  }
  
  /// Update ticket status
  /// MODULE 2: Updates in Supabase, falls back to local storage
  Future<bool> updateTicketStatus({
    required String ticketId,
    required String status,
  }) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        await SupabaseService.client!
            .from('emergency_tickets')
            .update({
              'status': _convertStatusToSupabase(status),
              'updated_at': DateTime.now().toIso8601String(),
              if (status == 'Resolved' || status == 'Cancelled')
                'resolved_at': DateTime.now().toIso8601String(),
            })
            .eq('ticket_id', ticketId);
        
        // Also update locally
        await _storageService.updateEmergencyTicketStatus(
          ticketId: ticketId,
          status: status,
        );
        
        // Auto-delete from Supabase if resolved or cancelled
        if (status == 'Resolved' || status == 'Cancelled') {
          await deleteTicket(ticketId);
        }
        
        if (kDebugMode) {
          print('✅ Ticket status updated in Supabase: $ticketId -> $status');
        }
        
        return true;
      } catch (e) {
        if (kDebugMode) {
          print('❌ Supabase update ticket error: $e');
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage
    final success = await _storageService.updateEmergencyTicketStatus(
      ticketId: ticketId,
      status: status,
    );
    
    return success;
  }
  
  /// Add message to ticket
  /// MODULE 2: Updates in Supabase, falls back to local storage
  Future<bool> addMessageToTicket({
    required String ticketId,
    required String message,
    required bool isUser,
  }) async {
    // Get current ticket
    final ticketResult = await getTicket(ticketId);
    if (ticketResult['success'] != true) {
      return false;
    }
    
    final ticket = ticketResult['ticket'] as Map<String, dynamic>;
    final chatMessages = List<Map<String, dynamic>>.from(
      ticket['chatMessages'] as List? ?? [],
    );
    
    chatMessages.add({
      'message': message,
      'isUser': isUser,
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        await SupabaseService.client!
            .from('emergency_tickets')
            .update({
              'chat_messages': chatMessages,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('ticket_id', ticketId);
        
        // Also update locally
        await _storageService.addMessageToEmergencyTicket(
          ticketId: ticketId,
          message: message,
          isUser: isUser,
        );
        
        return true;
      } catch (e) {
        if (kDebugMode) {
          print('Supabase add message error: $e');
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage
    return await _storageService.addMessageToEmergencyTicket(
      ticketId: ticketId,
      message: message,
      isUser: isUser,
    );
  }
  
  /// Get ticket by ID
  Future<Map<String, dynamic>> getTicket(String ticketId) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        final response = await SupabaseService.client!
            .from('emergency_tickets')
            .select()
            .eq('ticket_id', ticketId)
            .maybeSingle();
        
        if (response != null) {
          final ticket = Map<String, dynamic>.from(response);
          return {
            'success': true,
            'ticket': _convertSupabaseTicket(ticket),
            'source': 'supabase',
          };
        }
      } catch (e) {
        if (kDebugMode) {
          print('Supabase get ticket error: $e');
        }
      }
    }
    
    // Fallback to local storage
    final ticket = await _storageService.getEmergencyTicket(ticketId);
    if (ticket != null) {
      return {
        'success': true,
        'ticket': ticket,
        'source': 'local',
      };
    }
    
    return {
      'success': false,
      'ticket': null,
    };
  }
  
  /// Delete ticket from Supabase
  /// Called automatically when ticket is resolved or cancelled
  Future<bool> deleteTicket(String ticketId) async {
    if (!SupabaseService.isAvailable) {
      return false;
    }
    
    try {
      await SupabaseService.client!
          .from('emergency_tickets')
          .delete()
          .eq('ticket_id', ticketId);
      
      if (kDebugMode) {
        print('✅ Ticket deleted from Supabase: $ticketId');
      }
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Supabase delete ticket error: $e');
      }
      return false;
    }
  }
  
  /// Convert app status format to Supabase format
  String _convertStatusToSupabase(String appStatus) {
    switch (appStatus.toLowerCase()) {
      case 'waiting for response':
        return 'waiting_for_response';
      case 'responder connected':
        return 'responder_connected';
      case 'resolved':
        return 'resolved';
      case 'cancelled':
        return 'cancelled';
      default:
        return appStatus.toLowerCase().replaceAll(' ', '_');
    }
  }
  
  /// Convert Supabase ticket format to app format
  Map<String, dynamic> _convertSupabaseTicket(Map<String, dynamic> supabaseTicket) {
    return {
      'ticketId': supabaseTicket['ticket_id'] as String,
      'userId': supabaseTicket['user_id'] as String,
      'status': _convertStatus(supabaseTicket['status'] as String? ?? 'waiting_for_response'),
      'emergencyType': supabaseTicket['emergency_type'] as String?,
      'latitude': (supabaseTicket['latitude'] as num?)?.toDouble(),
      'longitude': (supabaseTicket['longitude'] as num?)?.toDouble(),
      'chatMessages': supabaseTicket['chat_messages'] as List<dynamic>? ?? [],
      'createdAt': supabaseTicket['created_at'] as String,
      'updatedAt': supabaseTicket['updated_at'] as String,
      'resolvedAt': supabaseTicket['resolved_at'] as String?,
    };
  }
  
  /// Convert Supabase status to app status format
  String _convertStatus(String supabaseStatus) {
    switch (supabaseStatus) {
      case 'waiting_for_response':
        return 'Waiting for Response';
      case 'responder_connected':
        return 'Responder Connected';
      case 'resolved':
        return 'Resolved';
      case 'cancelled':
        return 'Cancelled';
      default:
        return supabaseStatus.replaceAll('_', ' ');
    }
  }
}
