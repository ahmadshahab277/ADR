import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/storage_service.dart';

/// Splash Screen
/// Checks local storage for login state
/// If logged in → navigate to correct dashboard
/// Else → go to Login Screen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLoginAndNavigate();
  }

  /// Check login state from storage and navigate accordingly
  Future<void> _checkLoginAndNavigate() async {
    // Wait for splash display
    await Future.delayed(const Duration(seconds: 5));
    
    if (!mounted) return;

    // Load auth state from storage
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.loadAuthState();

    if (!mounted) return;

    // Navigate based on login state and role
    if (authProvider.isAuthenticated) {
      if (authProvider.userRole == 'user') {
        final storage = StorageService();
        final onboardingComplete = await storage.getOnboardingComplete();
        if (!mounted) return;
        if (onboardingComplete) {
          context.go('/user-home');
        } else {
          context.go('/onboarding');
        }
      } else if (authProvider.userRole == 'response_team') {
        context.go('/response-dashboard');
      } else {
        context.go('/login');
      }
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F4),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/images/splash_logo.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.8,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF853953)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
