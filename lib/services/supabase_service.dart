/// MODULE 2: Supabase Service
/// 
/// Central service for Supabase initialization and configuration.
/// Handles Supabase client setup and provides helper methods.
library;

import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  static SupabaseClient? _client;
  
  /// Initialize Supabase
  /// Call this in main() before runApp()
  static Future<void> initialize() async {
    // Only initialize if credentials are configured
    if (!SupabaseConfig.isConfigured) {
      print('⚠️ Supabase not configured. Using offline mode only.');
      return;
    }
    
    try {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        anonKey: SupabaseConfig.supabaseAnonKey,
      );
      
      _client = Supabase.instance.client;
      print('✅ Supabase initialized successfully');
    } catch (e) {
      print('❌ Supabase initialization failed: $e');
      print('⚠️ App will continue in offline mode');
    }
  }
  
  /// Get Supabase client instance
  static SupabaseClient? get client {
    if (!SupabaseConfig.isConfigured) {
      return null;
    }
    return _client ?? Supabase.instance.client;
  }
  
  /// Check if Supabase is available
  static bool get isAvailable {
    return SupabaseConfig.isConfigured && client != null;
  }
  
  /// Get current authenticated user
  static User? get currentUser {
    return client?.auth.currentUser;
  }
  
  /// Check if user is authenticated
  static bool get isAuthenticated {
    return currentUser != null;
  }
}






