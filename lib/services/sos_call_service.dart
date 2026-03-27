import 'package:url_launcher/url_launcher.dart';
import '../services/storage_service.dart';
// OFFLINE SOS FEATURE: Pakistan emergency services data
import '../data/emergency_services_data.dart';

/// SOS Call Service
/// OFFLINE SOS FEATURE: Maps emergency types to phone numbers
/// Opens phone dialer with appropriate emergency number
/// Uses Pakistan emergency services data
class SOSCallService {
  final StorageService _storageService = StorageService();

  /// Get phone number for emergency type
  /// OFFLINE SOS FEATURE: Uses Pakistan emergency services data
  String getEmergencyNumber(String emergencyType) {
    return getPrimaryEmergencyNumber(emergencyType);
  }

  /// Open phone dialer with emergency number
  /// OFFLINE SOS FEATURE: Uses tel: protocol to open dialer via SIM
  /// Opens native phone dialer with pre-filled number for user to call
  Future<bool> makeSOSCall(String emergencyType) async {
    try {
      final phoneNumber = getEmergencyNumber(emergencyType);
      
      // Clean phone number (remove spaces, dashes, etc.)
      final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      final uri = Uri.parse('tel:$cleanNumber');
      
      // Log the call attempt
      await _logCall(emergencyType, cleanNumber);
      
      // Launch phone dialer - use externalApplication to open native dialer app
      // This will redirect to the main phone dialer app with number pre-filled
      // User can then tap call button to make call via SIM
      if (await canLaunchUrl(uri)) {
        return await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        // If canLaunchUrl fails, try anyway - some devices don't check properly
        try {
          return await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        } catch (e) {
          return false;
        }
      }
    } catch (e) {
      // Return false on any error
      return false;
    }
  }

  /// Open phone dialer with specific phone number
  /// OFFLINE SOS FEATURE: For custom contacts - opens dialer via SIM
  /// Opens native phone dialer with pre-filled number for user to call
  Future<bool> makeCall(String phoneNumber) async {
    try {
      // Clean phone number (remove spaces, dashes, etc.)
      final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      final uri = Uri.parse('tel:$cleanNumber');
      
      // Log the call attempt
      await _logCall('Custom Contact', cleanNumber);
      
      // Launch phone dialer - use externalApplication to open native dialer app
      // This will redirect to the main phone dialer app with number pre-filled
      // User can then tap call button to make call via SIM
      if (await canLaunchUrl(uri)) {
        return await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        // If canLaunchUrl fails, try anyway - some devices don't check properly
        try {
          return await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        } catch (e) {
          return false;
        }
      }
    } catch (e) {
      // Return false on any error
      return false;
    }
  }

  /// Log call to local storage
  /// OFFLINE SOS FEATURE: Store call history
  Future<void> _logCall(String emergencyType, String phoneNumber) async {
    try {
      await _storageService.saveCallLog(
        emergencyType: emergencyType,
        phoneNumber: phoneNumber,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      // Silently fail - call logging is not critical
    }
  }

  /// Get all emergency service numbers
  /// OFFLINE SOS FEATURE: Returns list of emergency services from Pakistan data
  static List<Map<String, String>> getEmergencyServices() {
    // Return primary services for quick access
    return [
      {
        'name': 'Police Emergency',
        'number': getPrimaryEmergencyNumber('Crime'),
        'type': 'Crime',
        'category': 'Security',
      },
      {
        'name': 'Rescue 1122',
        'number': getPrimaryEmergencyNumber('Medical'),
        'type': 'Medical',
        'category': 'Medical / Rescue',
      },
      {
        'name': 'Fire Brigade',
        'number': getPrimaryEmergencyNumber('Fire'),
        'type': 'Fire',
        'category': 'Fire',
      },
      {
        'name': 'Disaster Management',
        'number': getPrimaryEmergencyNumber('Flood'),
        'type': 'Flood',
        'category': 'Disaster',
      },
    ];
  }

  /// OFFLINE SOS FEATURE: Get all Pakistan emergency services
  static List<EmergencyService> getAllPakistanServices() {
    return emergencyServicesPakistan;
  }

  /// OFFLINE SOS FEATURE: Get services by category
  static List<EmergencyService> getServicesByCategory(String category) {
    return getEmergencyServicesByCategory(category);
  }

  /// OFFLINE SOS FEATURE: Get services for emergency type
  static List<EmergencyService> getServicesForType(String emergencyType) {
    return getServicesForEmergencyType(emergencyType);
  }
}

