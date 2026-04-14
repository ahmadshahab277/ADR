import 'package:flutter/material.dart';
import 'package:location/location.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../services/emergency_detection_service.dart';
import '../../services/storage_service.dart';
// OFFLINE SOS FEATURE: Network detection and SOS call services
import '../../services/network_service.dart';
import '../../services/sos_call_service.dart';
// MODULE 2: Supabase ticket service
import '../../services/supabase_ticket_service.dart';
import '../../theme/app_theme.dart';

/// Chatbot Screen
/// Free rule-based chatbot for emergency reporting
/// Saves emergency requests to local storage
/// Checks for status updates and shows them
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Chat state
  final List<Map<String, dynamic>> _messages = [];
  final Set<String> _shownStatusMessages =
      {}; // Track shown status messages to prevent duplicates
  String? _selectedEmergencyType;
  String? _selectedPriority; // NEW FEATURE: Selected priority level
  String? _emergencyDescription; // NEW FEATURE: Emergency description/notes
  bool _descriptionRequested =
      false; // NEW FEATURE: Track if description was requested
  bool _locationRequested = false;
  LocationData? _currentLocation;
  bool _emergencySent = false;
  String? _currentEmergencyId;

  // NEW FEATURE: Emergency Mode state
  bool _emergencyMode = false;
  String? _emergencyTicketId;
  String _emergencyStatus =
      'Waiting for Response'; // 'Waiting for Response', 'Responder Connected', 'Resolved'
  final StorageService _storageService = StorageService();
  // OFFLINE SOS FEATURE: Network and SOS call services
  final NetworkService _networkService = NetworkService();
  final SOSCallService _sosCallService = SOSCallService();
  // MODULE 2: Supabase ticket service
  final SupabaseTicketService _ticketService = SupabaseTicketService();

  // Emergency types
  final List<String> _emergencyTypes = [
    'Fire',
    'Medical',
    'Flood',
    'Accident',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _shownStatusMessages.clear(); // Reset status messages tracking
    _checkForActiveEmergency();
    _startStatusPolling();
  }

  /// NEW FEATURE: Check for active emergency and restore chat
  Future<void> _checkForActiveEmergency() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.userId == null) {
      _addBotMessage('What type of emergency are you facing?');
      return;
    }

    // Check for regular emergency (not ticket-based)
    final emergencyProvider =
        Provider.of<EmergencyProvider>(context, listen: false);
    await emergencyProvider.loadUserLatestEmergency(authProvider.userId!);
    final latestEmergency = emergencyProvider.userLatestEmergency;

    if (latestEmergency != null) {
      final status = latestEmergency['status'] as String? ?? '';
      final emergencyId = latestEmergency['id'] as String;

      // Don't restore if resolved
      if (status != 'Resolved' && status != 'Cancelled') {
        setState(() {
          _emergencySent = true;
          _currentEmergencyId = emergencyId;
        });

        // Restore chat messages from storage
        final chatHistory = await _storageService.getEmergencyChat(emergencyId);
        if (chatHistory.isNotEmpty) {
          setState(() {
            _messages.clear();
            for (final msg in chatHistory) {
              _messages.add({
                'text':
                    msg['message'] as String? ?? msg['text'] as String? ?? '',
                'isUser': msg['isUser'] as bool? ?? false,
                'timestamp': DateTime.parse(msg['timestamp'] as String? ??
                    DateTime.now().toIso8601String()),
              });
            }
          });
        } else {
          // No chat history, show initial message
          _addBotMessage(
              'Emergency Status: $status\n\nYour emergency is still active.');
        }
        return;
      }
    }

    // MODULE 2: Check for active emergency ticket (Supabase first, then local)
    final activeTicketResult = await _ticketService.getActiveTicketForUser(authProvider.userId!);

    if (activeTicketResult['success'] == true && activeTicketResult['ticket'] != null) {
      final activeTicket = activeTicketResult['ticket'] as Map<String, dynamic>;
      
      // Resume emergency mode
      setState(() {
        _emergencyMode = true;
        _emergencyTicketId = activeTicket['ticketId'] as String;
        _emergencyStatus =
            activeTicket['status'] as String? ?? 'Waiting for Response';

        // Restore chat messages
        final chatMessages = List<Map<String, dynamic>>.from(
            activeTicket['chatMessages'] as List? ?? []);
        _messages.clear();
        for (final msg in chatMessages) {
          _messages.add({
            'text': msg['message'] as String,
            'isUser': msg['isUser'] as bool,
            'timestamp': DateTime.parse(msg['timestamp'] as String),
          });
        }
      });

      // Show status message
      _addBotMessage(
          'Emergency Mode Active\nTicket ID: $_emergencyTicketId\nStatus: $_emergencyStatus\n\nPlease stay here. Help is on the way.');
    } else {
      // Normal flow
      _addBotMessage('What type of emergency are you facing?');
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Start polling for status updates
  void _startStatusPolling() {
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        if (_emergencyMode && _emergencyTicketId != null) {
          _checkEmergencyTicketStatus(); // Check emergency ticket status
        } else if (_emergencySent && _currentEmergencyId != null) {
          _checkStatusUpdate(); // Check regular emergency status
        }
        _startStatusPolling(); // Continue polling
      }
    });
  }

  /// NEW FEATURE: Check emergency ticket status updates
  /// MODULE 2: Uses Supabase ticket service
  Future<void> _checkEmergencyTicketStatus() async {
    if (_emergencyTicketId == null) return;

    final ticketResult = await _ticketService.getTicket(_emergencyTicketId!);
    if (ticketResult['success'] != true || ticketResult['ticket'] == null) return;

    final ticket = ticketResult['ticket'] as Map<String, dynamic>;
    final newStatus = ticket['status'] as String? ?? 'Waiting for Response';

    if (newStatus != _emergencyStatus) {
      setState(() {
        _emergencyStatus = newStatus;
      });

      if (newStatus == 'Responder Connected') {
        if (!_shownStatusMessages.contains('ResponderConnected')) {
          _shownStatusMessages.add('ResponderConnected');
          _addBotMessage(
              '✅ Responder Connected\n\nA response team member is now connected. You can communicate directly.');
        }
      } else if (newStatus == 'Resolved' || newStatus == 'Cancelled') {
        if (!_shownStatusMessages.contains('TicketResolved')) {
          _shownStatusMessages.add('TicketResolved');
          _addBotMessage(
              '✅ Emergency ${newStatus == 'Resolved' ? 'Resolved' : 'Cancelled'}\n\nYour emergency has been ${newStatus == 'Resolved' ? 'resolved' : 'cancelled'}. Stay safe!\n\nYou can now report a new emergency if needed.');
          setState(() {
            _emergencyMode = false;
            _emergencyTicketId = null;
          });
        }
      }
    }
  }

  /// Show exit emergency mode dialog
  void _showExitEmergencyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit Emergency Mode?'),
        content: const Text(
          'You are currently in emergency mode. Are you sure you want to exit?\n\n'
          'Your emergency ticket will remain active, but you will leave the emergency chat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Stay Here'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/user-home');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandPrimaryDeep,
              foregroundColor: Colors.white,
            ),
            child: const Text('Exit to Home'),
          ),
        ],
      ),
    );
  }

  /// Check for status updates
  Future<void> _checkStatusUpdate() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final emergencyProvider =
        Provider.of<EmergencyProvider>(context, listen: false);

    if (authProvider.userId == null) return;

    await emergencyProvider.refreshUserEmergency(authProvider.userId!);
    final latestEmergency = emergencyProvider.userLatestEmergency;

    if (latestEmergency != null &&
        latestEmergency['id'] == _currentEmergencyId) {
      final status = latestEmergency['status'] as String;

      // NEW FEATURE: Check status timeline updates with duplicate prevention
      if (status == 'Accepted') {
        // Check if we already showed this message using tracking set
        if (!_shownStatusMessages.contains('Accepted')) {
          _shownStatusMessages.add('Accepted');
          _addBotMessage(
              '✅ Emergency accepted!\nResponse team is reviewing your case.');
        }
      } else if (status == 'On the Way') {
        // NEW FEATURE: Status Timeline - On the Way with ETA
        if (!_shownStatusMessages.contains('OnTheWay')) {
          _shownStatusMessages.add('OnTheWay');
          final etaMinutes = latestEmergency['etaMinutes'] as int? ?? 15;
          _addBotMessage(
              '🚑 Response team is on the way!\nThey will arrive in approximately $etaMinutes minutes.');
        }
      } else if (status == 'Resolved') {
        // Check if we already showed this message
        if (!_shownStatusMessages.contains('Resolved')) {
          _shownStatusMessages.add('Resolved');
          _addBotMessage('Your emergency has been resolved. Stay safe!');
        }
      }
    }
  }

  /// Add a bot message to the chat
  void _addBotMessage(String text) {
    if (!mounted) return;
    setState(() {
      _messages.add({
        'text': text,
        'isUser': false,
        'timestamp': DateTime.now(),
      });
    });
    // Scroll after state update
    Future.delayed(const Duration(milliseconds: 50), () {
      _scrollToBottom();
    });
  }

  /// Add a user message to the chat
  void _addUserMessage(String text) {
    if (!mounted) return;
    setState(() {
      _messages.add({
        'text': text,
        'isUser': true,
        'timestamp': DateTime.now(),
      });
    });
    // Scroll after state update
    Future.delayed(const Duration(milliseconds: 50), () {
      _scrollToBottom();
    });
    _saveChatToStorage(); // NEW FEATURE: Save chat after each message
  }

  /// NEW FEATURE: Save chat messages to storage
  Future<void> _saveChatToStorage() async {
    if (_currentEmergencyId == null) return;

    try {
      final chatHistory = _messages
          .map((msg) => {
                'message': msg['text'] as String,
                'isUser': msg['isUser'] as bool,
                'timestamp': (msg['timestamp'] as DateTime).toIso8601String(),
              })
          .toList();

      await _storageService.saveEmergencyChat(
        emergencyId: _currentEmergencyId!,
        messages: chatHistory,
      );
    } catch (e) {
      // Error saving chat
    }
  }

  /// NEW FEATURE: Handle user message with emergency detection
  Future<void> _handleUserMessage(String message) async {
    if (message.trim().isEmpty) return;

    // NEW FEATURE: If description is requested, handle it first
    if (_descriptionRequested) {
      _addUserMessage(message);
      _messageController.clear();
      _handleDescriptionInput(message);
      return;
    }

    // Add user message to chat
    _addUserMessage(message);
    _messageController.clear();

    // Check if message contains emergency keywords
    if (!_emergencyMode && EmergencyDetectionService.detectEmergency(message)) {
      // EMERGENCY DETECTED - Enter Emergency Mode
      await _enterEmergencyMode(message);
      return;
    }

    // MODULE 2: If in emergency mode, save message to ticket (Supabase)
    if (_emergencyMode && _emergencyTicketId != null) {
      await _ticketService.addMessageToTicket(
        ticketId: _emergencyTicketId!,
        message: message,
        isUser: true,
      );

      // Bot responds in emergency mode
      Future.delayed(const Duration(milliseconds: 500), () {
        _addBotMessage(
            'Message received. Please stay here. Help is on the way.');
      });
      return;
    }

    // Normal mode - continue with button flow
    Future.delayed(const Duration(milliseconds: 500), () {
      _addBotMessage(
          'Thank you for the information. Please continue with the emergency reporting process using the buttons above.');
    });
  }

  /// NEW FEATURE: Enter Emergency Mode when emergency is detected
  /// MODULE 2: Always creates ticket in Supabase, checks for existing active tickets
  Future<void> _enterEmergencyMode(String emergencyMessage) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final emergencyProvider =
        Provider.of<EmergencyProvider>(context, listen: false);
    if (authProvider.userId == null) return;

    // MODULE 2: Check if user already has an active ticket
    final activeTicketResult = await _ticketService.getActiveTicketForUser(authProvider.userId!);
    if (activeTicketResult['success'] == true && activeTicketResult['ticket'] != null) {
      final existingTicket = activeTicketResult['ticket'] as Map<String, dynamic>;
      final existingTicketId = existingTicket['ticketId'] as String;
      final existingStatus = existingTicket['status'] as String? ?? '';
      
      if (existingStatus != 'Resolved' && existingStatus != 'Cancelled') {
        // User already has an active ticket - restore it
        setState(() {
          _emergencyMode = true;
          _emergencyTicketId = existingTicketId;
          _emergencyStatus = existingStatus;
        });
        
        // Restore chat messages
        final chatMessages = List<Map<String, dynamic>>.from(
            existingTicket['chatMessages'] as List? ?? []);
        _messages.clear();
        for (final msg in chatMessages) {
          _messages.add({
            'text': msg['message'] as String,
            'isUser': msg['isUser'] as bool,
            'timestamp': DateTime.parse(msg['timestamp'] as String),
          });
        }
        
        _addBotMessage(
          '⚠️ You already have an active emergency ticket.\n\n'
          'Ticket ID: $existingTicketId\n'
          'Status: $existingStatus\n\n'
          'Continuing with existing emergency...',
        );
        await _ensureEmergencyMirroredToResponseTeam(
          userId: authProvider.userId!,
          emergencyType:
              (existingTicket['emergencyType'] as String?) ?? 'Other',
          emergencyMessage: emergencyMessage,
          emergencyProvider: emergencyProvider,
          latitude: (existingTicket['latitude'] as num?)?.toDouble() ?? 0.0,
          longitude: (existingTicket['longitude'] as num?)?.toDouble() ?? 0.0,
          ticketId: existingTicketId,
        );
        return;
      }
    }

    // Generate ticket ID
    final ticketId = EmergencyDetectionService.generateTicketId();
    final emergencyType =
        EmergencyDetectionService.classifyEmergencyType(emergencyMessage) ??
            'Other';

    setState(() {
      _emergencyMode = true;
      _emergencyTicketId = ticketId;
      _emergencyStatus = 'Waiting for Response';
    });

    // Get location if possible
    double? latitude;
    double? longitude;
    try {
      Location location = Location();
      bool serviceEnabled = await location.serviceEnabled();
      if (serviceEnabled) {
        PermissionStatus permissionGranted = await location.hasPermission();
        if (permissionGranted == PermissionStatus.granted) {
          final locationData = await location.getLocation();
          latitude = locationData.latitude;
          longitude = locationData.longitude;
        }
      }
    } catch (e) {
      // Location not available
    }

    // Create initial chat messages
    final chatMessages = <Map<String, dynamic>>[];
    for (final msg in _messages) {
      chatMessages.add({
        'message': msg['text'] as String,
        'isUser': msg['isUser'] as bool,
        'timestamp': (msg['timestamp'] as DateTime).toIso8601String(),
      });
    }

    // MODULE 2: Save emergency ticket to Supabase (always creates ticket)
    final ticketResult = await _ticketService.createTicket(
      ticketId: ticketId,
      userId: authProvider.userId!,
      status: 'Waiting for Response',
      chatMessages: chatMessages,
      emergencyType: emergencyType,
      latitude: latitude,
      longitude: longitude,
    );

    if (ticketResult['success'] != true) {
      // If ticket creation failed, still show emergency mode but warn user
      _addBotMessage(
        '🚨 EMERGENCY DETECTED 🚨\n\n'
        'Ticket ID: $ticketId\n'
        'Emergency Type: $emergencyType\n\n'
        '⚠️ Warning: Ticket creation had issues. Your emergency is being processed.\n'
        'Please stay here. Help is on the way.\n\n'
        'Status: Waiting for Response',
      );
    } else {
      // Show emergency confirmation
      _addBotMessage(
        '🚨 EMERGENCY DETECTED 🚨\n\n'
        'Ticket ID: $ticketId\n'
        'Emergency Type: $emergencyType\n\n'
        'Your emergency request has been received.\n'
        'Please stay here. Help is on the way.\n\n'
        'Status: Waiting for Response',
      );
    }

    // Ensure Response Team dashboard always receives this chat emergency.
    await _ensureEmergencyMirroredToResponseTeam(
      userId: authProvider.userId!,
      emergencyType: emergencyType,
      emergencyMessage: emergencyMessage,
      emergencyProvider: emergencyProvider,
      latitude: latitude ?? 0.0,
      longitude: longitude ?? 0.0,
      ticketId: ticketId,
    );
  }

  Future<void> _ensureEmergencyMirroredToResponseTeam({
    required String userId,
    required String emergencyType,
    required String emergencyMessage,
    required EmergencyProvider emergencyProvider,
    required double latitude,
    required double longitude,
    required String ticketId,
  }) async {
    await emergencyProvider.loadUserLatestEmergency(userId);
    final latest = emergencyProvider.userLatestEmergency;
    final latestStatus = (latest?['status'] as String?) ?? '';
    final latestMessage = (latest?['message'] as String?) ?? '';
    final hasActiveMirror = latest != null &&
        latestStatus != 'Resolved' &&
        latestStatus != 'Cancelled' &&
        latestMessage.contains('Ticket ID: $ticketId');
    if (hasActiveMirror) return;

    final mirroredMessage =
        '[Chat Emergency]\nTicket ID: $ticketId\n$emergencyMessage';
    final created = await emergencyProvider.addEmergency(
      userId: userId,
      emergencyType: emergencyType,
      latitude: latitude,
      longitude: longitude,
      message: mirroredMessage,
      priority: _selectedPriority ?? 'High',
    );
    if (created) return;

    // One short retry to improve reliability on flaky connections.
    await Future.delayed(const Duration(milliseconds: 900));
    await emergencyProvider.addEmergency(
      userId: userId,
      emergencyType: emergencyType,
      latitude: latitude,
      longitude: longitude,
      message: mirroredMessage,
      priority: _selectedPriority ?? 'High',
    );
  }

  /// Scroll to bottom of chat
  void _scrollToBottom() {
    // Use WidgetsBinding to ensure frame is rendered
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && _scrollController.position.maxScrollExtent > 0) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Handle emergency type selection
  void _selectEmergencyType(String type) {
    setState(() {
      _selectedEmergencyType = type;
    });

    _addUserMessage(type);

    // Bot responds with guidance
    Future.delayed(const Duration(milliseconds: 500), () {
      _addBotMessage(_getEmergencyGuidance(type));

      // NEW FEATURE: Ask for priority level with auto-recommendation
      Future.delayed(const Duration(milliseconds: 1000), () {
        final recommendedPriority = _getRecommendedPriority(type);
        _addBotMessage(
          'What is the priority level of this emergency?\n\n'
          '💡 Recommended: $recommendedPriority priority\n'
          '(You can choose a different level if needed)',
        );
        // Don't auto-select - let user choose
        // setState(() {
        //   _selectedPriority = recommendedPriority;
        // });
      });
    });
  }

  /// NEW FEATURE: Get recommended priority based on emergency type
  String _getRecommendedPriority(String emergencyType) {
    switch (emergencyType.toLowerCase()) {
      case 'fire':
        return 'High'; // Fire emergencies are always high priority
      case 'medical':
        return 'High'; // Medical emergencies are critical
      case 'flood':
        return 'High'; // Floods can be life-threatening
      case 'accident':
        return 'High'; // Accidents often need immediate response
      case 'other':
        return 'Medium'; // Other emergencies default to medium
      default:
        return 'Medium';
    }
  }

  /// NEW FEATURE: Handle priority selection
  void _selectPriority(String priority) {
    setState(() {
      _selectedPriority = priority;
    });

    _addUserMessage('Priority: $priority');

    // Show confirmation message
    Future.delayed(const Duration(milliseconds: 500), () {
      final recommendedPriority =
          _getRecommendedPriority(_selectedEmergencyType ?? 'Other');
      if (priority != recommendedPriority) {
        _addBotMessage('✓ Priority set to $priority. Proceeding...');
      } else {
        _addBotMessage('✓ $priority priority confirmed. Good choice!');
      }
    });

    // NEW FEATURE: Ask for emergency description/notes after priority
    Future.delayed(const Duration(milliseconds: 1500), () {
      _addBotMessage(
        'Please provide a brief description or any additional notes about the emergency.\n\n'
        '(This helps the response team understand the situation better. You can skip by typing "skip" or leaving it empty)',
      );
      setState(() {
        _descriptionRequested = true;
      });
    });
  }

  /// NEW FEATURE: Handle emergency description input
  void _handleDescriptionInput(String description) {
    if (description.trim().toLowerCase() == 'skip' ||
        description.trim().isEmpty) {
      setState(() {
        _emergencyDescription = null;
        _descriptionRequested = false;
      });
      _addUserMessage('Skipped');
      Future.delayed(const Duration(milliseconds: 500), () {
        _addBotMessage(
            'No problem. Proceeding without additional description...');
      });
    } else {
      setState(() {
        _emergencyDescription = description.trim();
        _descriptionRequested = false;
      });
      _addUserMessage(description.trim());
      Future.delayed(const Duration(milliseconds: 500), () {
        _addBotMessage('✓ Description saved. Thank you for the details.');
      });
    }

    // Ask for location permission after description (or skip)
    Future.delayed(const Duration(milliseconds: 1500), () {
      _addBotMessage(
          'Can we access your device location to help the response team?');
      setState(() {
        _locationRequested = true;
      });
    });
  }

  /// Get predefined guidance based on emergency type (rule-based logic)
  String _getEmergencyGuidance(String emergencyType) {
    switch (emergencyType.toLowerCase()) {
      case 'fire':
        return 'Fire Emergency Guidance:\n\n'
            '1. Stay calm and alert others\n'
            '2. Use stairs, not elevators\n'
            '3. Stay low to avoid smoke\n'
            '4. Feel doors before opening\n'
            '5. If trapped, signal for help from windows\n\n'
            'Help is on the way!';

      case 'medical':
        return 'Medical Emergency Guidance:\n\n'
            '1. Check if the person is conscious\n'
            '2. Call emergency services immediately\n'
            '3. Do not move the person if injured\n'
            '4. Apply first aid if trained\n'
            '5. Keep the person calm and comfortable\n\n'
            'Medical assistance is being dispatched!';

      case 'flood':
        return 'Flood Emergency Guidance:\n\n'
            '1. Move to higher ground immediately\n'
            '2. Avoid walking through floodwater\n'
            '3. Do not drive through flooded areas\n'
            '4. Stay informed with weather updates\n'
            '5. Evacuate if authorities recommend\n\n'
            'Rescue teams are being notified!';

      case 'accident':
        return 'Accident Emergency Guidance:\n\n'
            '1. Ensure your safety first\n'
            '2. Check for injuries\n'
            '3. Call emergency services\n'
            '4. Do not move injured persons\n'
            '5. Provide first aid if safe to do so\n\n'
            'Emergency response is on the way!';

      case 'other':
        return 'Emergency Guidance:\n\n'
            '1. Stay calm and assess the situation\n'
            '2. Move to a safe location if possible\n'
            '3. Call emergency services\n'
            '4. Follow instructions from authorities\n'
            '5. Help others if it is safe to do so\n\n'
            'Help is being sent to your location!';

      default:
        return 'Thank you for reporting. Help is on the way!';
    }
  }

  /// Request location permission and fetch location
  Future<void> _requestLocation() async {
    // Hide the buttons immediately
    setState(() {
      _locationRequested = false;
    });

    _addBotMessage('Requesting location access...');

    try {
      // Initialize location service with error handling
      Location location = Location();

      // Enable background mode to prevent null pointer issues
      try {
        await location.enableBackgroundMode(enable: false);
      } catch (e) {
        // Ignore background mode errors - not critical
      }

      // Check if location services are enabled
      bool serviceEnabled = false;
      try {
        serviceEnabled = await location.serviceEnabled();
      } catch (e) {
        serviceEnabled = false;
      }
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
        if (!serviceEnabled) {
          _addBotMessage(
              'Location services are disabled. Please enable them in device settings.');
          _sendEmergencyReport(latitude: 0.0, longitude: 0.0);
          return;
        }
      }

      // Check location permissions
      PermissionStatus permissionGranted = await location.hasPermission();

      // Handle different permission states
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await location.requestPermission();
      }

      // Check if permission was granted
      if (permissionGranted == PermissionStatus.denied ||
          permissionGranted == PermissionStatus.deniedForever) {
        _addBotMessage(
            'Location permission denied. Emergency report sent without location.');
        _sendEmergencyReport(latitude: 0.0, longitude: 0.0);
        return;
      }

      // Permission granted, get current location
      if (permissionGranted == PermissionStatus.granted ||
          permissionGranted == PermissionStatus.grantedLimited) {
        _addBotMessage('Fetching your location...');

        // Get current location with timeout
        _currentLocation = await location.getLocation().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw Exception('Location request timed out');
          },
        );

        // Show location in message
        final lat = _currentLocation?.latitude ?? 0.0;
        final lng = _currentLocation?.longitude ?? 0.0;

        if (lat != 0.0 && lng != 0.0) {
          _addBotMessage(
            'Location captured successfully.\n'
            'Coordinates: ${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
          );

          // Send emergency report with location
          Future.delayed(const Duration(milliseconds: 1000), () {
            _sendEmergencyReport(latitude: lat, longitude: lng);
          });
        } else {
          _addBotMessage(
              'Could not get location coordinates. Emergency report sent without location.');
          _sendEmergencyReport(latitude: 0.0, longitude: 0.0);
        }
      } else {
        _addBotMessage(
            'Location permission not available. Emergency report sent without location.');
        _sendEmergencyReport(latitude: 0.0, longitude: 0.0);
      }
    } catch (e) {
      // Improved error handling - don't show full stack trace to user
      String errorMessage = 'Unable to access location.';
      if (e.toString().contains('NullPointerException') ||
          e.toString().contains('null object reference')) {
        errorMessage =
            'Location service unavailable. Please check your device settings.';
      } else if (e.toString().contains('timeout') ||
          e.toString().contains('timed out')) {
        errorMessage = 'Location request timed out. Please try again.';
      } else if (e.toString().contains('permission')) {
        errorMessage = 'Location permission denied.';
      }

      _addBotMessage('$errorMessage\nEmergency report sent without location.');
      _sendEmergencyReport(latitude: 0.0, longitude: 0.0);
    }
  }

  /// Deny location access
  void _denyLocation() {
    setState(() {
      _locationRequested = false;
    });

    _addBotMessage(
        'Location access denied. Emergency report sent without location.');

    Future.delayed(const Duration(milliseconds: 1000), () {
      _sendEmergencyReport(latitude: 0.0, longitude: 0.0);
    });
  }

  /// Send emergency report and save to local storage
  /// OFFLINE SOS FEATURE: Checks internet connectivity and falls back to SOS call if offline
  Future<void> _sendEmergencyReport({
    required double latitude,
    required double longitude,
  }) async {
    if (_emergencySent) return;

    setState(() {
      _emergencySent = true;
    });

    // Get providers
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final emergencyProvider =
        Provider.of<EmergencyProvider>(context, listen: false);

    if (authProvider.userId == null || _selectedEmergencyType == null) {
      _addBotMessage('Error: Unable to send emergency. Please try again.');
      return;
    }

    // OFFLINE SOS FEATURE: Check internet connectivity
    final hasInternet = await _networkService.hasInternetConnection();

    if (!hasInternet) {
      // OFFLINE SOS FEATURE: No internet - trigger SOS call fallback
      _addBotMessage(
        '⚠️ No internet connection detected.\n'
        'Opening phone dialer for direct emergency call...',
      );

      // Show confirmation dialog before calling
      if (!mounted) return;
      final shouldCall = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Offline SOS Call'),
          content: Text(
            'No internet connection. Open phone dialer to call ${_sosCallService.getEmergencyNumber(_selectedEmergencyType!)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.brandPrimaryDeep,
                foregroundColor: Colors.white,
              ),
              child: const Text('Call Now'),
            ),
          ],
        ),
      );

      if (shouldCall == true) {
        if (!mounted) return;
        final phoneNumber =
            _sosCallService.getEmergencyNumber(_selectedEmergencyType!);
        final callSuccess =
            await _sosCallService.makeSOSCall(_selectedEmergencyType!);
        if (callSuccess) {
          _addBotMessage(
            '✅ Phone dialer opened with number: $phoneNumber\n'
            'Please tap the call button to make the emergency call.\n\n'
            'Your emergency will be saved locally and sent when internet is available.',
          );
        } else {
          _addBotMessage(
            '❌ Unable to open phone dialer automatically.\n'
            'Please manually dial: $phoneNumber\n'
            'Or try tapping the call button again.',
          );
        }
      } else {
        _addBotMessage(
            'SOS call cancelled. Please try again when internet is available.');
      }

      // Still save emergency locally for when internet returns
      _currentEmergencyId = DateTime.now().millisecondsSinceEpoch.toString();
      String emergencyMessage = 'Emergency type: $_selectedEmergencyType';
      if (_emergencyDescription != null && _emergencyDescription!.isNotEmpty) {
        emergencyMessage += '\n\nDescription: $_emergencyDescription';
      }

      await emergencyProvider.addEmergency(
        userId: authProvider.userId!,
        emergencyType: _selectedEmergencyType!,
        latitude: latitude,
        longitude: longitude,
        message: emergencyMessage,
        priority: _selectedPriority ?? 'Medium',
      );

      setState(() {
        _emergencySent = false; // Allow retry when online
      });
      return;
    }

    // OFFLINE SOS FEATURE: Internet available - proceed with normal flow
    // Generate emergency ID
    _currentEmergencyId = DateTime.now().millisecondsSinceEpoch.toString();

    // NEW FEATURE: Build message with description if available
    String emergencyMessage = 'Emergency type: $_selectedEmergencyType';
    if (_emergencyDescription != null && _emergencyDescription!.isNotEmpty) {
      emergencyMessage += '\n\nDescription: $_emergencyDescription';
    }

    // Save emergency to local storage
    final success = await emergencyProvider.addEmergency(
      userId: authProvider.userId!,
      emergencyType: _selectedEmergencyType!,
      latitude: latitude,
      longitude: longitude,
      message: emergencyMessage, // NEW FEATURE: Include description in message
      priority: _selectedPriority ?? 'Medium', // NEW FEATURE: Include priority
    );

    if (success) {
      _addBotMessage(
          'Your emergency details and location have been sent to the response team.');

      Future.delayed(const Duration(milliseconds: 1000), () {
        _addBotMessage('Waiting for response...');
      });
    } else {
      _addBotMessage('Error saving emergency. Please try again.');
      setState(() {
        _emergencySent = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_emergencyMode,
      onPopInvokedWithResult: (didPop, result) async {
        if (_emergencyMode && !didPop) {
          // Show exit dialog instead of just blocking
          _showExitEmergencyDialog();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.brandSurface,
        appBar: AppBar(
          elevation: 0,
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.support_agent, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _emergencyMode ? 'Emergency Mode' : 'Emergency Assistant',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.brandSurface,
                      ),
                    ),
                    if (_emergencyMode && _emergencyTicketId != null)
                      Text(
                        _emergencyStatus,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.brandSurface.withValues(alpha: 0.9),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          backgroundColor:
              _emergencyMode ? AppTheme.brandPrimary : AppTheme.brandPrimaryDeep,
          foregroundColor: AppTheme.brandSurface,
          iconTheme: const IconThemeData(color: AppTheme.brandSurface),
          leading: _emergencyMode
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                  onPressed: () => _showExitEmergencyDialog(),
                  tooltip: 'Exit Emergency Mode',
                )
              : IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                  onPressed: () => context.go('/user-home'),
                ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Chat Messages Area
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.brandSurface,
                        AppTheme.brandSurface.withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _messages.length +
                        (_selectedEmergencyType == null && !_emergencySent && !_emergencyMode && _currentEmergencyId == null ? 1 : 0) +
                        (_selectedEmergencyType != null && _selectedPriority == null ? 1 : 0) +
                        (_descriptionRequested ? 1 : 0) +
                        (_locationRequested ? 1 : 0),
                    itemBuilder: (context, index) {
                      return _buildListItem(context, index);
                    },
                  ),
                ),
              ),
              // SOS Call Button
              if (_selectedEmergencyType != null && !_emergencySent)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: AppTheme.brandGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.brandPrimary.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showSOSCallDialog(),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.phone, color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'SOS Emergency Call',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              // Input Area
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.brandInk.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.brandSurface,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppTheme.brandDivider),
                        ),
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: 'Type your message...',
                            hintStyle: TextStyle(color: AppTheme.brandTextSecondary.withValues(alpha: 0.65)),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                          ),
                          style: const TextStyle(color: AppTheme.brandInk, fontSize: 15),
                          onSubmitted: (value) {
                            if (value.trim().isNotEmpty) {
                              _handleUserMessage(value.trim());
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppTheme.brandGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.brandPrimary.withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            if (_messageController.text.trim().isNotEmpty) {
                              _handleUserMessage(_messageController.text.trim());
                            }
                          },
                          borderRadius: BorderRadius.circular(24),
                          child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build list item with proper constraints
  Widget _buildListItem(BuildContext context, int index) {
    final screenWidth = MediaQuery.of(context).size.width;
    final availableWidth = screenWidth - 32;
    
    Widget item;
    
    // Only show emergency type options if no active emergency
    final shouldShowEmergencyTypes = _selectedEmergencyType == null && 
                                     !_emergencySent && 
                                     !_emergencyMode && 
                                     _currentEmergencyId == null;
    
    if (shouldShowEmergencyTypes && index == _messages.length) {
      item = _buildEmergencyTypeOptions();
    } else {
      int emergencyTypeButtonsCount = shouldShowEmergencyTypes ? 1 : 0;
      if (_selectedEmergencyType != null &&
          _selectedPriority == null &&
          index == _messages.length + emergencyTypeButtonsCount) {
        item = _buildPriorityOptions();
      } else {
        int emergencyTypeButtonsShown = shouldShowEmergencyTypes ? 1 : 0;
        int priorityButtonsShown = (_selectedEmergencyType != null && _selectedPriority == null) ? 1 : 0;
        int descriptionInputShown = _descriptionRequested ? 1 : 0;
        if (_descriptionRequested &&
            index == _messages.length + emergencyTypeButtonsShown + priorityButtonsShown) {
          item = _buildDescriptionInput();
        } else if (_locationRequested &&
            index == _messages.length + emergencyTypeButtonsShown + priorityButtonsShown + descriptionInputShown) {
          item = _buildLocationPermissionButtons();
        } else {
          final messageIndex = index > _messages.length ? index - 1 : index;
          if (messageIndex < _messages.length) {
            final message = _messages[messageIndex];
            item = _buildMessageBubble(message['isUser'] as bool, message['text'] as String);
          } else {
            return const SizedBox.shrink();
          }
        }
      }
    }
    
    return SizedBox(
      width: availableWidth,
      child: item,
    );
  }

  /// Build message bubble - Modern design
  Widget _buildMessageBubble(bool isUser, String text) {
    final screenWidth = MediaQuery.of(context).size.width;
    final maxBubbleWidth = screenWidth * 0.75;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SizedBox(
        width: double.infinity,
        child: Row(
          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  gradient: AppTheme.brandGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.support_agent, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Container(
                constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: isUser ? AppTheme.brandGradient : null,
                  color: isUser ? null : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(isUser ? 20 : 4),
                    bottomRight: Radius.circular(isUser ? 4 : 20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isUser
                          ? AppTheme.brandPrimary.withValues(alpha: 0.22)
                          : AppTheme.brandInk.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  text,
                  style: TextStyle(
                    color: isUser ? Colors.white : AppTheme.brandInk,
                    fontSize: 15,
                    height: 1.5,
                    fontWeight: isUser ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ),
            ),
            if (isUser) ...[
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.brandPrimary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person, color: AppTheme.brandPrimary, size: 18),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Build emergency type selection - Modern card design
  Widget _buildEmergencyTypeOptions() {
    final Map<String, IconData> typeIcons = {
      'Fire': Icons.local_fire_department,
      'Medical': Icons.medical_services,
      'Flood': Icons.water_drop,
      'Accident': Icons.car_crash,
      'Other': Icons.warning,
    };
    
    final Map<String, Color> typeColors = {
      'Fire': AppTheme.brandPrimary,
      'Medical': AppTheme.brandPrimaryDeep,
      'Flood': Color.lerp(AppTheme.brandPrimary, AppTheme.brandPrimaryDeep, 0.4)!,
      'Accident': AppTheme.brandPrimary.withValues(alpha: 0.88),
      'Other': AppTheme.brandInk.withValues(alpha: 0.5),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _emergencyTypes.map((type) {
          final icon = typeIcons[type] ?? Icons.warning;
          final color = typeColors[type] ?? AppTheme.brandInk;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _selectEmergencyType(type),
                borderRadius: BorderRadius.circular(16),
                splashColor: AppTheme.brandPrimary.withValues(alpha: 0.08),
                highlightColor: AppTheme.brandPrimary.withValues(alpha: 0.04),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.brandPrimary.withValues(alpha: 0.12),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.brandInk.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [color, color.withValues(alpha: 0.78)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          type,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.brandInk,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          size: 22, color: AppTheme.brandTextSecondary),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Build priority selection - Modern card design
  Widget _buildPriorityOptions() {
    final recommendedPriority = _getRecommendedPriority(_selectedEmergencyType ?? 'Other');
    
    final priorities = [
      {'name': 'High', 'color': AppTheme.brandPrimaryDeep, 'icon': Icons.priority_high},
      {'name': 'Medium', 'color': AppTheme.brandPrimary, 'icon': Icons.remove_circle_outline},
      {'name': 'Low', 'color': AppTheme.brandInk, 'icon': Icons.arrow_downward},
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Recommended priority hint
          if (_selectedPriority == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppTheme.brandSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.brandPrimary.withValues(alpha: 0.35), width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: AppTheme.brandGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lightbulb_outline, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Recommended',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.brandPrimaryDeep,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$recommendedPriority Priority',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.brandPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          // Priority cards
          Row(
            children: priorities.map((priority) {
              final name = priority['name'] as String;
              final color = priority['color'] as Color;
              final icon = priority['icon'] as IconData;
              final isRecommended = name == recommendedPriority;
              final isSelected = _selectedPriority == name;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: priorities.indexOf(priority) == 0 ? 0 : 6,
                    right: priorities.indexOf(priority) == priorities.length - 1 ? 0 : 6,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _selectPriority(name),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 100,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? LinearGradient(
                                  colors: [color, color.withValues(alpha: 0.8)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          color: isSelected ? null : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isRecommended && _selectedPriority == null
                                ? AppTheme.brandPrimary
                                : isSelected
                                    ? color
                                    : AppTheme.brandDivider,
                            width: isRecommended && _selectedPriority == null ? 2.5 : isSelected ? 2 : 1.5,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icon,
                              size: 24,
                              color: isSelected ? Colors.white : color,
                            ),
                            const SizedBox(height: 6),
                            Flexible(
                              child: Text(
                                name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                  color: isSelected ? Colors.white : color,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isRecommended && _selectedPriority == null) ...[
                              const SizedBox(height: 2),
                              const Icon(Icons.star_rounded, size: 12, color: AppTheme.brandPrimary),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Build description input - Modern design
  Widget _buildDescriptionInput() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.brandSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.brandPrimary.withValues(alpha: 0.28), width: 2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brandPrimary.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppTheme.brandGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.description, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Emergency Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.brandInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _messageController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Describe the emergency situation...',
                  hintStyle: TextStyle(color: AppTheme.brandTextSecondary.withValues(alpha: 0.65)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                ),
                style: const TextStyle(color: AppTheme.brandInk, fontSize: 15),
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    _handleDescriptionInput(value.trim());
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => _handleDescriptionInput('skip'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  child: Text(
                    'Skip',
                    style: TextStyle(
                      color: AppTheme.brandTextSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.brandGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        if (_messageController.text.trim().isNotEmpty) {
                          _handleDescriptionInput(_messageController.text.trim());
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        child: Text(
                          'Submit',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build location permission buttons - Modern design
  Widget _buildLocationPermissionButtons() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _requestLocation(),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: AppTheme.brandGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.brandPrimary.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_on, color: Colors.white, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Allow Location',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _denyLocation,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.brandDivider, width: 2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.close, color: AppTheme.brandTextSecondary, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Deny',
                        style: TextStyle(
                          color: AppTheme.brandTextSecondary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// OFFLINE SOS FEATURE: Show SOS call confirmation dialog
  Future<void> _showSOSCallDialog() async {
    if (_selectedEmergencyType == null) {
      _addBotMessage('Please select an emergency type first.');
      return;
    }

    final phoneNumber =
        _sosCallService.getEmergencyNumber(_selectedEmergencyType!);
    final emergencyTypeName = _selectedEmergencyType!;

    final shouldCall = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('SOS Call'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Emergency Type: $emergencyTypeName'),
            const SizedBox(height: 8),
            Text('Phone Number: $phoneNumber'),
            const SizedBox(height: 16),
            const Text(
              'This will open the phone dialer. You will need to complete the call manually.',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandPrimaryDeep,
              foregroundColor: Colors.white,
            ),
            child: const Text('Call Now'),
          ),
        ],
      ),
    );

    if (shouldCall == true) {
      if (!mounted) return;
      final phoneNumber =
          _sosCallService.getEmergencyNumber(_selectedEmergencyType!);
      final callSuccess =
          await _sosCallService.makeSOSCall(_selectedEmergencyType!);
      if (callSuccess) {
        _addBotMessage(
          '✅ Phone dialer opened for $emergencyTypeName emergency.\n'
          'Number: $phoneNumber\n'
          'Please tap the call button to make the emergency call.',
        );
      } else {
        _addBotMessage(
          '❌ Unable to open phone dialer automatically.\n'
          'Please manually dial: $phoneNumber\n'
          'Or try tapping the call button again.',
        );
      }
    }
  }
}
