import 'package:flutter/foundation.dart';
// MODULE 2: Supabase authentication service
import '../services/supabase_auth_service.dart';
import '../services/storage_service.dart';

/// Authentication Provider
/// Manages user authentication state
/// MODULE 2: Uses Supabase Auth with offline fallback to SharedPreferences
class AuthProvider with ChangeNotifier {
  // MODULE 2: Supabase auth service (handles storage internally)
  final SupabaseAuthService _supabaseAuthService = SupabaseAuthService();
  final StorageService _storageService = StorageService();
  
  bool _isAuthenticated = false;
  String? _userEmail;
  String? _userName;
  String? _userRole; // 'user' or 'response_team'
  String? _userId;

  bool get isAuthenticated => _isAuthenticated;
  String? get userEmail => _userEmail;
  String? get userName => _userName;
  String? get userRole => _userRole;
  String? get userId => _userId;

  /// Load authentication state from storage
  /// MODULE 2: Checks Supabase session first, then local storage
  Future<void> loadAuthState() async {
    try {
      Map<String, dynamic>? session =
          await _supabaseAuthService.getCurrentSession();

      // Extra fallback for APK cold starts.
      if (session == null) {
        final local = await _storageService.getLoginSession();
        if (local != null) {
          session = {
            'userId': local['userId'],
            'email': local['email'],
            'name': local['name'],
            'role': local['role'],
            'source': 'local',
          };
        }
      }

      final restoredUserId = (session?['userId'] as String?) ?? '';
      if (restoredUserId.isNotEmpty) {
        _isAuthenticated = true;
        _userId = restoredUserId;
        _userEmail = (session?['email'] as String?) ?? '';
        _userName = (session?['name'] as String?) ?? 'User';
        _userRole = (session?['role'] as String?) ?? 'user';

        await _supabaseAuthService.saveSessionLocally(
          userId: _userId!,
          email: _userEmail!,
          name: _userName!,
          role: _userRole!,
        );
        notifyListeners();
        return;
      }

      _isAuthenticated = false;
      _userEmail = null;
      _userName = null;
      _userRole = null;
      _userId = null;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading auth state: $e');
      }
      try {
        final local = await _storageService.getLoginSession();
        if (local != null && (local['userId'] ?? '').isNotEmpty) {
          _isAuthenticated = true;
          _userId = local['userId'];
          _userEmail = local['email'];
          _userName = local['name'];
          _userRole = local['role'];
          notifyListeners();
          return;
        }
      } catch (_) {}

      _isAuthenticated = false;
      _userEmail = null;
      _userName = null;
      _userRole = null;
      _userId = null;
      notifyListeners();
    }
  }

  String? _lastError;

  String? get lastError => _lastError;

  /// Signup new user
  /// MODULE 2: Uses Supabase Auth, falls back to local storage
  Future<bool> signup({
    required String email,
    required String name,
    required String password,
    required String role,
  }) async {
    _lastError = null;
    try {
      // MODULE 2: Use Supabase auth service
      final result = await _supabaseAuthService.signup(
        email: email,
        name: name,
        password: password,
        role: role,
      );

      if (result['success'] == true) {
        // Auto-login after signup
        _isAuthenticated = true;
        _userEmail = result['email'] as String;
        _userName = result['name'] as String;
        _userRole = result['role'] as String;
        _userId = result['userId'] as String;
        
        // Save session locally
        await _supabaseAuthService.saveSessionLocally(
          userId: _userId!,
          email: _userEmail!,
          name: _userName!,
          role: _userRole!,
        );
        
        notifyListeners();
        return true;
      }

      // Store error message
      _lastError = result['error'] as String? ?? 'Signup failed. Email may already be registered.';
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Signup error: $e');
      }
      _lastError = 'Signup failed. Please try again.';
      return false;
    }
  }

  /// Login user
  /// MODULE 2: Uses Supabase Auth, falls back to local storage
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _lastError = null;
    try {
      // MODULE 2: Use Supabase auth service
      final result = await _supabaseAuthService.signIn(
        email: email,
        password: password,
      );

      if (result['success'] == true) {
        _isAuthenticated = true;
        _userEmail = result['email'] as String?;
        _userName = result['name'] as String?;
        _userRole = result['role'] as String?;
        _userId = result['userId'] as String?;
        
        // Save session locally (always, with safe defaults)
        await _supabaseAuthService.saveSessionLocally(
          userId: _userId ?? '',
          email: _userEmail ?? email,
          name: _userName ?? 'User',
          role: _userRole ?? 'user',
        );
        
        notifyListeners();
        return true;
      }

      // Store error message
      _lastError = result['error'] as String? ?? 'Login failed. Please check your credentials.';
      // Clear state on login failure
      _isAuthenticated = false;
      _userEmail = null;
      _userName = null;
      _userRole = null;
      _userId = null;
      notifyListeners();
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Login error: $e');
      }
      _lastError = 'Login failed. Please try again.';
      // Clear state on login failure
      _isAuthenticated = false;
      _userEmail = null;
      _userName = null;
      _userRole = null;
      _userId = null;
      notifyListeners();
      return false;
    }
  }

  /// Logout user
  /// MODULE 2: Signs out from Supabase and clears local session
  Future<void> logout() async {
    try {
      // MODULE 2: Sign out from Supabase
      await _supabaseAuthService.signOut();
      
      // Clear local state
      _isAuthenticated = false;
      _userEmail = null;
      _userName = null;
      _userRole = null;
      _userId = null;
      notifyListeners();
    } catch (e) {
      // Even if storage fails, clear the state
      _isAuthenticated = false;
      _userEmail = null;
      _userName = null;
      _userRole = null;
      _userId = null;
      notifyListeners();
      if (kDebugMode) {
        print('Logout error: $e');
      }
    }
  }

  /// Update profile fields for current user.
  Future<bool> updateProfile({
    required String name,
    String? phone,
    String? address,
    String? avatarPath,
  }) async {
    _lastError = null;
    try {
      final result = await _supabaseAuthService.updateProfile(
        name: name,
        phone: phone,
        address: address,
        avatarPath: avatarPath,
      );

      if (result['success'] == true) {
        _userName = result['name'] as String? ?? name;
        _userEmail = result['email'] as String? ?? _userEmail;

        if (_userId != null &&
            _userEmail != null &&
            _userName != null &&
            _userRole != null) {
          await _supabaseAuthService.saveSessionLocally(
            userId: _userId!,
            email: _userEmail!,
            name: _userName!,
            role: _userRole!,
          );
        }
        notifyListeners();
        return true;
      }

      _lastError = result['error'] as String? ?? 'Failed to update profile.';
      return false;
    } catch (e) {
      _lastError = 'Failed to update profile.';
      return false;
    }
  }

  /// Update email and/or password for current user in Supabase auth.
  Future<bool> updateCredentials({
    required String currentPassword,
    String? newEmail,
    String? newPassword,
  }) async {
    _lastError = null;
    try {
      final result = await _supabaseAuthService.updateCredentials(
        currentPassword: currentPassword,
        newEmail: newEmail,
        newPassword: newPassword,
      );

      if (result['success'] == true) {
        _userEmail = result['email'] as String? ?? _userEmail;
        if (_userId != null &&
            _userEmail != null &&
            _userName != null &&
            _userRole != null) {
          await _supabaseAuthService.saveSessionLocally(
            userId: _userId!,
            email: _userEmail!,
            name: _userName!,
            role: _userRole!,
          );
        }
        notifyListeners();
        return true;
      }

      _lastError =
          result['error'] as String? ?? 'Failed to update credentials.';
      return false;
    } catch (e) {
      _lastError = 'Failed to update credentials.';
      return false;
    }
  }
}
