import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Network Service
/// OFFLINE SOS FEATURE: Detects internet connectivity
/// Used to determine if offline SOS call fallback should be triggered
class NetworkService {
  final Connectivity _connectivity = Connectivity();

  /// Check if device has internet connectivity
  /// Returns true if connected, false if offline
  Future<bool> hasInternetConnection() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      
      // Check if connected to any network
      if (connectivityResult == ConnectivityResult.none) {
        // Browser connectivity detection is often inaccurate.
        // Let web flows attempt network requests and fallback gracefully.
        if (kIsWeb) return true;
        return false;
      }
      
      // For mobile/wifi/ethernet, we assume internet is available
      // In a real app, you might want to ping a server to verify actual internet access
      return connectivityResult != ConnectivityResult.none;
    } catch (e) {
      // If detection fails on web, allow online attempts.
      if (kIsWeb) return true;
      // If check fails, assume offline for safety
      return false;
    }
  }

  /// Get current connectivity status
  Future<ConnectivityResult> getConnectivityStatus() async {
    try {
      return await _connectivity.checkConnectivity();
    } catch (e) {
      return ConnectivityResult.none;
    }
  }

  /// Stream of connectivity changes
  Stream<ConnectivityResult> get connectivityStream => _connectivity.onConnectivityChanged;
}








