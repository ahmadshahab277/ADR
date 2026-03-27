/// Emergency Detection Service
/// Detects emergency keywords in user messages
/// Classifies messages as emergency or non-emergency
class EmergencyDetectionService {
  // Emergency keywords that trigger emergency mode
  static const List<String> _emergencyKeywords = [
    'emergency',
    'sos',
    'help',
    'danger',
    'accident',
    'medical',
    'fire',
    'assault',
    'injury',
    'injured',
    'hurt',
    'bleeding',
    'unconscious',
    'trapped',
    'stuck',
    'flood',
    'earthquake',
    'disaster',
    'critical',
    'urgent',
    'life-threatening',
    'life threatening',
    'dying',
    'dying',
    'heart attack',
    'stroke',
    'choking',
    'drowning',
    'crash',
    'collision',
    'explosion',
    'bomb',
    'threat',
    'attack',
    'robbery',
    'theft',
    'violence',
    'abuse',
    'kidnapping',
    'missing',
    'lost',
    'stranded',
    'stuck',
  ];

  /// Detect if a message contains emergency keywords
  /// Returns true if emergency is detected
  static bool detectEmergency(String message) {
    final lowerMessage = message.toLowerCase();
    
    // Check for emergency keywords
    for (final keyword in _emergencyKeywords) {
      if (lowerMessage.contains(keyword.toLowerCase())) {
        return true;
      }
    }
    
    // Check for explicit emergency phrases
    final emergencyPhrases = [
      'need help',
      'help me',
      'call ambulance',
      'call police',
      'call fire',
      '911',
      '999',
      'emergency services',
      'immediate help',
      'right now',
      'asap',
      'as soon as possible',
    ];
    
    for (final phrase in emergencyPhrases) {
      if (lowerMessage.contains(phrase)) {
        return true;
      }
    }
    
    return false;
  }

  /// Generate a unique emergency ticket ID
  static String generateTicketId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 10000).toString().padLeft(4, '0');
    return 'EMG-$timestamp-$random';
  }

  /// Classify emergency type from message
  static String? classifyEmergencyType(String message) {
    final lowerMessage = message.toLowerCase();
    
    if (lowerMessage.contains('fire') || lowerMessage.contains('burning') || lowerMessage.contains('smoke')) {
      return 'Fire';
    }
    if (lowerMessage.contains('medical') || lowerMessage.contains('hospital') || 
        lowerMessage.contains('ambulance') || lowerMessage.contains('doctor') ||
        lowerMessage.contains('heart') || lowerMessage.contains('stroke') ||
        lowerMessage.contains('bleeding') || lowerMessage.contains('unconscious')) {
      return 'Medical';
    }
    if (lowerMessage.contains('flood') || lowerMessage.contains('water') || lowerMessage.contains('drowning')) {
      return 'Flood';
    }
    if (lowerMessage.contains('accident') || lowerMessage.contains('crash') || lowerMessage.contains('collision')) {
      return 'Accident';
    }
    if (lowerMessage.contains('assault') || lowerMessage.contains('attack') || 
        lowerMessage.contains('robbery') || lowerMessage.contains('violence')) {
      return 'Other';
    }
    
    return null; // Unknown type
  }
}











