/// MODULE 2: Supabase Authentication Service
/// 
/// Handles all authentication operations with Supabase Auth.
/// Provides fallback to local storage when Supabase is unavailable.
library;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

/// Authentication service using Supabase Auth
/// Falls back to local storage if Supabase is unavailable
class SupabaseAuthService {
  final StorageService _storageService = StorageService();
  
  /// Sign up new user
  /// MODULE 2: Uses Supabase Auth, falls back to local storage
  Future<Map<String, dynamic>> signup({
    required String email,
    required String name,
    required String password,
    required String role,
  }) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        // Sign up with Supabase Auth
        final response = await SupabaseService.client!.auth.signUp(
          email: email,
          password: password,
          data: {
            'name': name,
            'role': role,
          },
        );
        
        if (response.user != null) {
          // Update user profile with name and role
          await SupabaseService.client!.from('users').update({
            'name': name,
            'role': role,
          }).eq('id', response.user!.id);
          
          return {
            'success': true,
            'userId': response.user!.id,
            'email': email,
            'name': name,
            'role': role,
            'source': 'supabase',
          };
        }
      } catch (e) {
        if (kDebugMode) {
          print('Supabase signup error: $e');
        }
        // If email confirmation is required, return specific error
        if (e is AuthException && e.message.contains('email_not_confirmed')) {
          return {
            'success': false,
            'error': 'Please check your email and confirm your account before signing in.',
            'requiresConfirmation': true,
          };
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage (offline mode)
    final success = await _storageService.saveUser(
      email: email,
      name: name,
      password: password,
      role: role,
    );
    
    if (success) {
      final user = await _storageService.getUser(email);
      if (user != null) {
        return {
          'success': true,
          'userId': user['id'] as String,
          'email': email,
          'name': name,
          'role': role,
          'source': 'local',
        };
      }
    }
    
    return {
      'success': false,
      'error': 'Signup failed',
    };
  }
  
  /// Sign in user
  /// MODULE 2: Uses Supabase Auth, falls back to local storage
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    // Try Supabase first
    if (SupabaseService.isAvailable) {
      try {
        final response = await SupabaseService.client!.auth.signInWithPassword(
          email: email,
          password: password,
        );
        
        if (response.user != null) {
          // Fetch user profile from public.users table
          final profile = await SupabaseService.client!
              .from('users')
              .select()
              .eq('id', response.user!.id)
              .single();
          
          final profileData = Map<String, dynamic>.from(profile);
          
          return {
            'success': true,
            'userId': response.user!.id,
            'email': response.user!.email ?? email,
            'name': profileData['name'] as String? ?? 'User',
            'role': profileData['role'] as String? ?? 'user',
            'source': 'supabase',
          };
        }
      } catch (e) {
        if (kDebugMode) {
          print('Supabase signin error: $e');
        }
        // If email confirmation is required, return specific error
        if (e is AuthException) {
          if (e.message.contains('email_not_confirmed') || 
              e.statusCode == '400' && e.message.contains('Email not confirmed')) {
            return {
              'success': false,
              'error': 'Please check your email and confirm your account before signing in. If you just signed up, check your inbox for the confirmation email.',
              'requiresConfirmation': true,
            };
          }
          // Return auth error message
          return {
            'success': false,
            'error': e.message,
          };
        }
        // Fall through to local storage fallback
      }
    }
    
    // Fallback to local storage (offline mode)
    final user = await _storageService.getUser(email);
    
    if (user == null) {
      return {
        'success': false,
        'error': 'User not found',
      };
    }
    
    // Check password (in real app, this would be hashed)
    if (user['password'] != password) {
      return {
        'success': false,
        'error': 'Wrong password',
      };
    }
    
    return {
      'success': true,
      'userId': user['id'] as String,
      'email': email,
      'name': user['name'] as String,
      'role': user['role'] as String,
      'source': 'local',
    };
  }
  
  /// Sign out user
  /// MODULE 2: Signs out from Supabase and clears local session
  Future<void> signOut() async {
    // Sign out from Supabase
    if (SupabaseService.isAvailable) {
      try {
        await SupabaseService.client!.auth.signOut();
      } catch (e) {
        if (kDebugMode) {
          print('Supabase signout error: $e');
        }
      }
    }
    
    // Clear local session
    await _storageService.clearLoginSession();
  }
  
  /// Get current session
  /// MODULE 2: Checks Supabase session first, then local storage
  Future<Map<String, dynamic>?> getCurrentSession() async {
    // Check Supabase session first
    if (SupabaseService.isAvailable) {
      try {
        final user = SupabaseService.currentUser;
        if (user != null) {
          // Fetch user profile
          final profile = await SupabaseService.client!
              .from('users')
              .select()
              .eq('id', user.id)
              .single();
          
          final profileData = Map<String, dynamic>.from(profile);
          
          return {
            'userId': user.id,
            'email': user.email ?? '',
            'name': profileData['name'] as String? ?? 'User',
            'role': profileData['role'] as String? ?? 'user',
            'source': 'supabase',
          };
        } else {
          // If Supabase currentUser is temporarily unavailable at startup,
          // keep users signed in using the last valid local session.
          final localSession = await _storageService.getLoginSession();
          if (localSession != null) {
            return {
              'userId': localSession['userId'],
              'email': localSession['email'],
              'name': localSession['name'],
              'role': localSession['role'],
              'source': 'local',
            };
          }
          return null;
        }
      } catch (e) {
        if (kDebugMode) {
          print('Supabase session error: $e');
        }
        // Preserve login across restarts/network hiccups by falling back
        // to saved local session when Supabase check fails.
        final localSession = await _storageService.getLoginSession();
        if (localSession != null) {
          return {
            'userId': localSession['userId'],
            'email': localSession['email'],
            'name': localSession['name'],
            'role': localSession['role'],
            'source': 'local',
          };
        }
        return null;
      }
    }
    
    // Fallback to local storage only if Supabase is not configured
    final localSession = await _storageService.getLoginSession();
    if (localSession != null) {
      return {
        'userId': localSession['userId'],
        'email': localSession['email'],
        'name': localSession['name'],
        'role': localSession['role'],
        'source': 'local',
      };
    }
    return null;
  }
  
  /// Save session locally (for offline persistence)
  Future<bool> saveSessionLocally({
    required String userId,
    required String email,
    required String name,
    required String role,
  }) async {
    return await _storageService.saveLoginSession(
      email: email,
      name: name,
      role: role,
      userId: userId,
    );
  }

  /// Update current user profile data (name/phone/address/avatar) in Supabase Auth metadata.
  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phone,
    String? address,
    String? avatarPath,
  }) async {
    if (!SupabaseService.isAvailable || SupabaseService.currentUser == null) {
      return {
        'success': false,
        'error': 'Session unavailable. Please login again.',
      };
    }

    try {
      final metadata = <String, dynamic>{
        'name': name,
        'phone': phone?.trim() ?? '',
        'address': address?.trim() ?? '',
        'avatar_path': avatarPath ?? '',
      };

      await SupabaseService.client!.auth.updateUser(
        UserAttributes(data: metadata),
      );

      // Keep public.users name in sync if table is available.
      try {
        await SupabaseService.client!
            .from('users')
            .update({'name': name})
            .eq('id', SupabaseService.currentUser!.id);
      } catch (_) {
        // Non-blocking: auth metadata update is the source of truth for optional fields.
      }

      final refreshed = SupabaseService.currentUser;
      return {
        'success': true,
        'email': refreshed?.email ?? '',
        'name': (refreshed?.userMetadata?['name'] as String?)?.trim().isNotEmpty == true
            ? refreshed!.userMetadata!['name'] as String
            : name,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e is AuthException ? e.message : 'Profile update failed.',
      };
    }
  }

  /// Update email and/or password in Supabase Auth.
  Future<Map<String, dynamic>> updateCredentials({
    required String currentPassword,
    String? newEmail,
    String? newPassword,
  }) async {
    if (!SupabaseService.isAvailable || SupabaseService.currentUser == null) {
      return {
        'success': false,
        'error': 'Session unavailable. Please login again.',
      };
    }

    final user = SupabaseService.currentUser!;
    final email = user.email;
    if (email == null || email.isEmpty) {
      return {
        'success': false,
        'error': 'Current account email unavailable.',
      };
    }

    try {
      // Re-authenticate with current password before sensitive changes.
      await SupabaseService.client!.auth.signInWithPassword(
        email: email,
        password: currentPassword,
      );

      final hasEmailChange = newEmail != null && newEmail.trim().isNotEmpty;
      final hasPasswordChange =
          newPassword != null && newPassword.trim().isNotEmpty;

      if (!hasEmailChange && !hasPasswordChange) {
        return {
          'success': false,
          'error': 'No new email or password provided.',
        };
      }

      await SupabaseService.client!.auth.updateUser(
        UserAttributes(
          email: hasEmailChange ? newEmail.trim() : null,
          password: hasPasswordChange ? newPassword.trim() : null,
        ),
      );

      return {
        'success': true,
        'email': hasEmailChange ? newEmail.trim() : email,
        'message': hasEmailChange
            ? 'Credentials updated. Check your new email for confirmation.'
            : 'Password updated successfully.',
      };
    } catch (e) {
      return {
        'success': false,
        'error': e is AuthException ? e.message : 'Credential update failed.',
      };
    }
  }
}

