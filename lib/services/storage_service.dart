import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Storage Service
/// Manages all local storage operations using SharedPreferences
/// Stores: user info, login state, emergency requests
class StorageService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserName = 'user_name';
  static const String _keyUserRole = 'user_role';
  static const String _keyUserId = 'user_id';
  static const String _keyUsers = 'users'; // Store all registered users
  static const String _keyEmergencies = 'emergencies'; // Store all emergency requests
  static const String _keyEmergencyTickets = 'emergency_tickets'; // Store emergency tickets with chat history
  static const String _keyActiveEmergencyTicket = 'active_emergency_ticket'; // Current active emergency ticket ID
  static const String _keyOnboardingComplete = 'onboarding_complete';
  static const String _keyLastSyncTime = 'last_sync_time';

  /// Get SharedPreferences instance
  Future<SharedPreferences> get _prefs async => await SharedPreferences.getInstance();

  // ==================== USER MANAGEMENT ====================

  /// Save user registration data
  Future<bool> saveUser({
    required String email,
    required String name,
    required String password,
    required String role, // 'user' or 'response_team'
  }) async {
    try {
      final prefs = await _prefs;
      
      // Get existing users
      final usersJson = prefs.getString(_keyUsers) ?? '{}';
      final users = Map<String, dynamic>.from(json.decode(usersJson));
      
      // Generate user ID
      final userId = DateTime.now().millisecondsSinceEpoch.toString();
      
      // Save user data
      users[email] = {
        'id': userId,
        'email': email,
        'name': name,
        'password': password, // In real app, this would be hashed
        'role': role,
      };
      
      // Save back to storage
      await prefs.setString(_keyUsers, json.encode(users));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get user by email
  Future<Map<String, dynamic>?> getUser(String email) async {
    try {
      final prefs = await _prefs;
      final usersJson = prefs.getString(_keyUsers) ?? '{}';
      final users = Map<String, dynamic>.from(json.decode(usersJson));
      return users[email] as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  /// Save login session
  Future<bool> saveLoginSession({
    required String email,
    required String name,
    required String role,
    required String userId,
  }) async {
    try {
      final prefs = await _prefs;
      await prefs.setBool(_keyIsLoggedIn, true);
      await prefs.setString(_keyUserEmail, email);
      await prefs.setString(_keyUserName, name);
      await prefs.setString(_keyUserRole, role);
      await prefs.setString(_keyUserId, userId);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get current login session
  Future<Map<String, String>?> getLoginSession() async {
    try {
      final prefs = await _prefs;
      final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
      
      if (!isLoggedIn) return null;
      
      return {
        'email': prefs.getString(_keyUserEmail) ?? '',
        'name': prefs.getString(_keyUserName) ?? '',
        'role': prefs.getString(_keyUserRole) ?? '',
        'userId': prefs.getString(_keyUserId) ?? '',
      };
    } catch (e) {
      return null;
    }
  }

  /// Clear login session (logout)
  Future<bool> clearLoginSession() async {
    try {
      final prefs = await _prefs;
      await prefs.remove(_keyIsLoggedIn);
      await prefs.remove(_keyUserEmail);
      await prefs.remove(_keyUserName);
      await prefs.remove(_keyUserRole);
      await prefs.remove(_keyUserId);
      return true;
    } catch (e) {
      return false;
    }
  }

  // ==================== EMERGENCY MANAGEMENT ====================

  /// Save emergency request
  Future<bool> saveEmergency({
    required String emergencyId,
    required String userId,
    required String emergencyType,
    required double latitude,
    required double longitude,
    String? message,
    String? priority, // NEW FEATURE: Priority level (High/Medium/Low)
  }) async {
    try {
      final prefs = await _prefs;
      
      // Get existing emergencies
      final emergenciesJson = prefs.getString(_keyEmergencies) ?? '[]';
      final emergencies = List<Map<String, dynamic>>.from(json.decode(emergenciesJson));
      
      // Create new emergency
      final emergency = {
        'id': emergencyId,
        'userId': userId,
        'type': emergencyType,
        'latitude': latitude,
        'longitude': longitude,
        'message': message ?? '',
        'priority': priority ?? 'Medium', // NEW FEATURE: Default to Medium if not specified
        'status': 'Sent', // NEW FEATURE: Status Timeline - Sent → Accepted → On the Way → Resolved
        'statusHistory': [ // NEW FEATURE: Track status timeline
          {
            'status': 'Sent',
            'timestamp': DateTime.now().toIso8601String(),
          }
        ],
        'chatHistory': [], // NEW FEATURE: Chat messages
        'canCancel': true, // NEW FEATURE: Can cancel if status is Sent/Pending
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };
      
      emergencies.add(emergency);
      
      // Save back to storage
      await prefs.setString(_keyEmergencies, json.encode(emergencies));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get all emergencies
  Future<List<Map<String, dynamic>>> getAllEmergencies() async {
    try {
      final prefs = await _prefs;
      final emergenciesJson = prefs.getString(_keyEmergencies) ?? '[]';
      return List<Map<String, dynamic>>.from(json.decode(emergenciesJson));
    } catch (e) {
      return [];
    }
  }

  /// Get emergencies by user ID
  Future<List<Map<String, dynamic>>> getEmergenciesByUserId(String userId) async {
    try {
      final allEmergencies = await getAllEmergencies();
      return allEmergencies.where((e) => e['userId'] == userId).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get emergency by ID
  Future<Map<String, dynamic>?> getEmergencyById(String emergencyId) async {
    try {
      final allEmergencies = await getAllEmergencies();
      return allEmergencies.firstWhere(
        (e) => e['id'] == emergencyId,
        orElse: () => {},
      );
    } catch (e) {
      return null;
    }
  }

  /// Update emergency status
  Future<bool> updateEmergencyStatus({
    required String emergencyId,
    required String status, // NEW FEATURE: 'Sent', 'Accepted', 'On the Way', 'Resolved'
  }) async {
    try {
      final prefs = await _prefs;
      
      // Get existing emergencies
      final emergenciesJson = prefs.getString(_keyEmergencies) ?? '[]';
      final emergencies = List<Map<String, dynamic>>.from(json.decode(emergenciesJson));
      
      // Find and update emergency
      final index = emergencies.indexWhere((e) => e['id'] == emergencyId);
      if (index != -1) {
        emergencies[index]['status'] = status;
        emergencies[index]['updatedAt'] = DateTime.now().toIso8601String();
        
        // NEW FEATURE: Add to status history
        if (emergencies[index]['statusHistory'] == null) {
          emergencies[index]['statusHistory'] = [];
        }
        final statusHistory = List<Map<String, dynamic>>.from(emergencies[index]['statusHistory'] as List);
        statusHistory.add({
          'status': status,
          'timestamp': DateTime.now().toIso8601String(),
        });
        emergencies[index]['statusHistory'] = statusHistory;
        
        // NEW FEATURE: Store ETA when status changes to "On the Way"
        if (status == 'On the Way') {
          emergencies[index]['etaMinutes'] = 15; // Default 15 minutes
          emergencies[index]['etaSetAt'] = DateTime.now().toIso8601String();
        }
        
        // Save back to storage
        await prefs.setString(_keyEmergencies, json.encode(emergencies));
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// NEW FEATURE: Update emergency ETA
  Future<bool> updateEmergencyETA({
    required String emergencyId,
    required int etaMinutes,
  }) async {
    try {
      final prefs = await _prefs;
      
      // Get existing emergencies
      final emergenciesJson = prefs.getString(_keyEmergencies) ?? '[]';
      final emergencies = List<Map<String, dynamic>>.from(json.decode(emergenciesJson));
      
      // Find and update emergency
      final index = emergencies.indexWhere((e) => e['id'] == emergencyId);
      if (index != -1) {
        emergencies[index]['etaMinutes'] = etaMinutes;
        emergencies[index]['etaSetAt'] = DateTime.now().toIso8601String();
        emergencies[index]['updatedAt'] = DateTime.now().toIso8601String();
        
        // Save back to storage
        await prefs.setString(_keyEmergencies, json.encode(emergencies));
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get latest emergency for a user
  Future<Map<String, dynamic>?> getLatestEmergencyForUser(String userId) async {
    try {
      final userEmergencies = await getEmergenciesByUserId(userId);
      if (userEmergencies.isEmpty) return null;
      
      // Sort by creation time (newest first)
      userEmergencies.sort((a, b) {
        final aTime = DateTime.parse(a['createdAt'] as String);
        final bTime = DateTime.parse(b['createdAt'] as String);
        return bTime.compareTo(aTime);
      });
      
      return userEmergencies.first;
    } catch (e) {
      return null;
    }
  }

  // ==================== EMERGENCY TICKET MANAGEMENT ====================

  /// Save emergency ticket with chat history
  Future<bool> saveEmergencyTicket({
    required String ticketId,
    required String userId,
    required String status, // 'Waiting for Response', 'Responder Connected', 'Resolved'
    required List<Map<String, dynamic>> chatMessages,
    String? emergencyType,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final prefs = await _prefs;
      
      // Get existing tickets
      final ticketsJson = prefs.getString(_keyEmergencyTickets) ?? '{}';
      final tickets = Map<String, dynamic>.from(json.decode(ticketsJson));
      
      // Create or update ticket
      tickets[ticketId] = {
        'ticketId': ticketId,
        'userId': userId,
        'status': status,
        'emergencyType': emergencyType,
        'latitude': latitude,
        'longitude': longitude,
        'chatMessages': chatMessages,
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
        'resolvedAt': status == 'Resolved' ? DateTime.now().toIso8601String() : null,
      };
      
      // Save back to storage
      await prefs.setString(_keyEmergencyTickets, json.encode(tickets));
      
      // Set as active ticket if not resolved
      if (status != 'Resolved') {
        await prefs.setString(_keyActiveEmergencyTicket, ticketId);
      }
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get emergency ticket by ID
  Future<Map<String, dynamic>?> getEmergencyTicket(String ticketId) async {
    try {
      final prefs = await _prefs;
      final ticketsJson = prefs.getString(_keyEmergencyTickets) ?? '{}';
      final tickets = Map<String, dynamic>.from(json.decode(ticketsJson));
      return tickets[ticketId] as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  /// Get active emergency ticket for user
  Future<Map<String, dynamic>?> getActiveEmergencyTicket(String userId) async {
    try {
      final prefs = await _prefs;
      final activeTicketId = prefs.getString(_keyActiveEmergencyTicket);
      
      if (activeTicketId == null) return null;
      
      final ticket = await getEmergencyTicket(activeTicketId);
      
      // Verify it belongs to user and is not resolved
      if (ticket != null && 
          ticket['userId'] == userId && 
          ticket['status'] != 'Resolved') {
        return ticket;
      }
      
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Update emergency ticket status
  Future<bool> updateEmergencyTicketStatus({
    required String ticketId,
    required String status,
  }) async {
    try {
      final prefs = await _prefs;
      
      // Get existing tickets
      final ticketsJson = prefs.getString(_keyEmergencyTickets) ?? '{}';
      final tickets = Map<String, dynamic>.from(json.decode(ticketsJson));
      
      if (tickets.containsKey(ticketId)) {
        final ticket = Map<String, dynamic>.from(tickets[ticketId] as Map);
        ticket['status'] = status;
        ticket['updatedAt'] = DateTime.now().toIso8601String();
        
        if (status == 'Resolved') {
          ticket['resolvedAt'] = DateTime.now().toIso8601String();
          // Clear active ticket
          await prefs.remove(_keyActiveEmergencyTicket);
        }
        
        tickets[ticketId] = ticket;
        await prefs.setString(_keyEmergencyTickets, json.encode(tickets));
        return true;
      }
      
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Add message to emergency ticket chat
  Future<bool> addMessageToEmergencyTicket({
    required String ticketId,
    required String message,
    required bool isUser,
  }) async {
    try {
      final ticket = await getEmergencyTicket(ticketId);
      if (ticket == null) return false;
      
      final chatMessages = List<Map<String, dynamic>>.from(ticket['chatMessages'] as List);
      chatMessages.add({
        'message': message,
        'isUser': isUser,
        'timestamp': DateTime.now().toIso8601String(),
      });
      
      ticket['chatMessages'] = chatMessages;
      ticket['updatedAt'] = DateTime.now().toIso8601String();
      
      // Save updated ticket
      final prefs = await _prefs;
      final ticketsJson = prefs.getString(_keyEmergencyTickets) ?? '{}';
      final tickets = Map<String, dynamic>.from(json.decode(ticketsJson));
      tickets[ticketId] = ticket;
      await prefs.setString(_keyEmergencyTickets, json.encode(tickets));
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get all emergency tickets for a user
  Future<List<Map<String, dynamic>>> getUserEmergencyTickets(String userId) async {
    try {
      final prefs = await _prefs;
      final ticketsJson = prefs.getString(_keyEmergencyTickets) ?? '{}';
      final tickets = Map<String, dynamic>.from(json.decode(ticketsJson));
      
      final userTickets = <Map<String, dynamic>>[];
      tickets.forEach((key, value) {
        final ticket = value as Map<String, dynamic>;
        if (ticket['userId'] == userId) {
          userTickets.add(ticket);
        }
      });
      
      // Sort by creation time (newest first)
      userTickets.sort((a, b) {
        final aTime = DateTime.parse(a['createdAt'] as String);
        final bTime = DateTime.parse(b['createdAt'] as String);
        return bTime.compareTo(aTime);
      });
      
      return userTickets;
    } catch (e) {
      return [];
    }
  }

  /// NEW FEATURE: Save emergency chat messages
  Future<bool> saveEmergencyChat({
    required String emergencyId,
    required List<Map<String, dynamic>> messages,
  }) async {
    try {
      final prefs = await _prefs;
      final emergenciesJson = prefs.getString(_keyEmergencies) ?? '[]';
      final emergencies = List<Map<String, dynamic>>.from(json.decode(emergenciesJson));
      
      final index = emergencies.indexWhere((e) => e['id'] == emergencyId);
      if (index != -1) {
        emergencies[index]['chatHistory'] = messages;
        emergencies[index]['updatedAt'] = DateTime.now().toIso8601String();
        await prefs.setString(_keyEmergencies, json.encode(emergencies));
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// NEW FEATURE: Get emergency chat messages
  Future<List<Map<String, dynamic>>> getEmergencyChat(String emergencyId) async {
    try {
      final emergency = await getEmergencyById(emergencyId);
      if (emergency != null) {
        final chatHistory = emergency['chatHistory'] as List<dynamic>? ?? [];
        return chatHistory.map((msg) => Map<String, dynamic>.from(msg)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ==================== OFFLINE SOS FEATURE: EMERGENCY CONTACTS ====================

  static const String _keyEmergencyContacts = 'emergency_contacts';

  Future<Map<String, dynamic>> _readEmergencyContactsMap(
      SharedPreferences prefs) async {
    final contactsJson = prefs.getString(_keyEmergencyContacts);
    if (contactsJson == null || contactsJson.trim().isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final decoded = json.decode(contactsJson);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      // Backward compatibility: if previous data was saved as list, migrate it.
      if (decoded is List) {
        final migrated = <String, dynamic>{};
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            final id = (item['id']?.toString().trim().isNotEmpty ?? false)
                ? item['id'].toString()
                : DateTime.now().microsecondsSinceEpoch.toString();
            migrated[id] = {
              'id': id,
              'name': (item['name'] ?? '').toString(),
              'phoneNumber':
                  (item['phoneNumber'] ?? item['phone'] ?? '').toString(),
              'createdAt': (item['createdAt'] ?? DateTime.now().toIso8601String())
                  .toString(),
            };
          }
        }
        await prefs.setString(_keyEmergencyContacts, json.encode(migrated));
        return migrated;
      }
    } catch (_) {
      // If corrupted JSON, reset contacts storage to avoid permanent save failures.
      await prefs.setString(_keyEmergencyContacts, '{}');
    }
    return <String, dynamic>{};
  }

  /// OFFLINE SOS FEATURE: Save emergency contact
  Future<bool> saveEmergencyContact({
    required String contactId,
    required String name,
    required String phoneNumber,
  }) async {
    try {
      final prefs = await _prefs;
      final contacts = await _readEmergencyContactsMap(prefs);
      
      contacts[contactId] = {
        'id': contactId,
        'name': name,
        'phoneNumber': phoneNumber,
        'createdAt': DateTime.now().toIso8601String(),
      };
      
      await prefs.setString(_keyEmergencyContacts, json.encode(contacts));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// OFFLINE SOS FEATURE: Get all emergency contacts
  Future<List<Map<String, dynamic>>> getEmergencyContacts() async {
    try {
      final prefs = await _prefs;
      final contacts = await _readEmergencyContactsMap(prefs);
      
      final contactsList = <Map<String, dynamic>>[];
      contacts.forEach((key, value) {
        final item = Map<String, dynamic>.from(value as Map);
        item['id'] = (item['id'] ?? key).toString();
        item['name'] = (item['name'] ?? '').toString();
        item['phoneNumber'] =
            (item['phoneNumber'] ?? item['phone'] ?? '').toString();
        contactsList.add(item);
      });
      
      // Sort by name
      contactsList.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
      
      return contactsList;
    } catch (e) {
      return [];
    }
  }

  /// OFFLINE SOS FEATURE: Delete emergency contact
  Future<bool> deleteEmergencyContact(String contactId) async {
    try {
      final prefs = await _prefs;
      final contacts = await _readEmergencyContactsMap(prefs);
      
      contacts.remove(contactId);
      await prefs.setString(_keyEmergencyContacts, json.encode(contacts));
      return true;
    } catch (e) {
      return false;
    }
  }

  // ==================== OFFLINE SOS FEATURE: CALL LOG ====================

  static const String _keyCallLogs = 'call_logs';

  /// OFFLINE SOS FEATURE: Save call log entry
  Future<bool> saveCallLog({
    required String emergencyType,
    required String phoneNumber,
    required DateTime timestamp,
  }) async {
    try {
      final prefs = await _prefs;
      final logsJson = prefs.getString(_keyCallLogs) ?? '[]';
      final logs = List<Map<String, dynamic>>.from(json.decode(logsJson));
      
      final logId = DateTime.now().millisecondsSinceEpoch.toString();
      logs.add({
        'id': logId,
        'emergencyType': emergencyType,
        'phoneNumber': phoneNumber,
        'timestamp': timestamp.toIso8601String(),
      });
      
      // Keep only last 100 logs
      if (logs.length > 100) {
        logs.removeRange(0, logs.length - 100);
      }
      
      await prefs.setString(_keyCallLogs, json.encode(logs));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// OFFLINE SOS FEATURE: Get all call logs
  Future<List<Map<String, dynamic>>> getCallLogs() async {
    try {
      final prefs = await _prefs;
      final logsJson = prefs.getString(_keyCallLogs) ?? '[]';
      final decoded = json.decode(logsJson);
      
      // Ensure it's a list
      if (decoded is! List) {
        return [];
      }
      
      final logs = List<Map<String, dynamic>>.from(decoded);
      
      // Sort by timestamp (newest first) with error handling
      try {
        logs.sort((a, b) {
          try {
            final aTimestamp = a['timestamp'] as String?;
            final bTimestamp = b['timestamp'] as String?;
            
            if (aTimestamp == null || bTimestamp == null) {
              return 0; // Keep original order if timestamp is missing
            }
            
            final aTime = DateTime.parse(aTimestamp);
            final bTime = DateTime.parse(bTimestamp);
            return bTime.compareTo(aTime);
          } catch (e) {
            return 0; // Keep original order if parsing fails
          }
        });
      } catch (e) {
        // If sorting fails, return logs as-is
      }
      
      return logs;
    } catch (e) {
      // Return empty list on any error
      return [];
    }
  }

  /// OFFLINE SOS FEATURE: Clear all call logs
  Future<bool> clearCallLogs() async {
    try {
      final prefs = await _prefs;
      await prefs.remove(_keyCallLogs);
      return true;
    } catch (e) {
      return false;
    }
  }

  // ==================== ONBOARDING & LAST SYNC ====================

  Future<bool> getOnboardingComplete() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyOnboardingComplete) ?? false;
  }

  Future<void> setOnboardingComplete(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyOnboardingComplete, value);
  }

  Future<DateTime?> getLastSyncTime() async {
    final prefs = await _prefs;
    final s = prefs.getString(_keyLastSyncTime);
    if (s == null) return null;
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  Future<void> setLastSyncTime(DateTime time) async {
    final prefs = await _prefs;
    await prefs.setString(_keyLastSyncTime, time.toIso8601String());
  }
}

