import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/emergency_provider.dart';
// UI/UX IMPROVEMENT: Enhanced theme
import 'theme/app_theme.dart';

// Screens
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/user/user_home_screen.dart';
import 'screens/user/chatbot_screen.dart';
import 'screens/user/emergency_history_screen.dart';
import 'screens/user/emergency_chat_screen.dart';
// OFFLINE SOS FEATURE: New screens for offline SOS calls
import 'screens/user/emergency_support_screen.dart';
import 'screens/user/emergency_contacts_screen.dart';
import 'screens/user/call_log_screen.dart';
// OFFLINE SAFE-ZONE MODULE: Safe zone and shelter screen
import 'screens/user/safe_zone_screen.dart';
import 'screens/user/settings_screen.dart';
import 'screens/user/help_support_screen.dart';
import 'screens/user/account_information_screen.dart';
import 'screens/user/change_password_screen.dart';
import 'screens/legal/terms_screen.dart';
import 'screens/legal/privacy_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/user/emergency_mode_screen.dart';
import 'screens/user/alerts_screen.dart';
import 'screens/response/response_dashboard_screen.dart';
import 'screens/response/emergency_detail_screen.dart';
import 'screens/response/response_history_screen.dart';
import 'screens/response/response_chat_screen.dart';
import 'screens/auth/email_confirmation_screen.dart';

// MODULE 2: Supabase service
import 'services/supabase_service.dart';

/// Disaster SOS App - Module 2 (Backend & Real-Time Sync)
///
/// This app provides:
/// - User emergency reporting via chatbot
/// - Response Team portal for managing emergencies
/// - Rule-based chatbot (free, offline)
/// - Location access (permission + fetch only)
/// - MODULE 2: Supabase backend integration with offline fallback
/// - MODULE 2: Real-time status updates using Supabase Realtime
/// - Local storage using SharedPreferences (offline fallback)
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // MODULE 2: Initialize Supabase
  await SupabaseService.initialize();
  
  // Preload Noto Sans Arabic (Urdu/Arabic support) before first frame
  // Prevents "missing characters" + debugger pause on web
  await GoogleFonts.pendingFonts([
    GoogleFonts.notoSansArabic(),
    GoogleFonts.notoSansArabicTextTheme(),
  ]);
  
  runApp(const DisasterSOSApp());
}

class DisasterSOSApp extends StatefulWidget {
  const DisasterSOSApp({super.key});

  @override
  State<DisasterSOSApp> createState() => _DisasterSOSAppState();
}

class _DisasterSOSAppState extends State<DisasterSOSApp> {
  DateTime? _lastBackPressedAt;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Authentication Provider - manages user login state
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        // Emergency Provider - manages emergency requests and status
        ChangeNotifierProvider(create: (_) => EmergencyProvider()),
      ],
      child: MaterialApp.router(
        title: 'Disaster SOS',
        debugShowCheckedModeBanner: false,
        // UI/UX IMPROVEMENT: Enhanced theme with better colors and typography
        theme: AppTheme.lightTheme,
        routerConfig: _router,
        builder: (context, child) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;
              
              final router = GoRouter.of(context);
              
              // Get current location
              final currentLocation = router.routerDelegate.currentConfiguration.uri.path;
              
              // If we're at splash or login, allow exit
              if (currentLocation == '/splash' || currentLocation == '/login') {
                SystemNavigator.pop();
                return;
              }

              // Required behavior:
              // - From any non-home screen: go to home first
              // - From home screen: exit app
              final isResponseFlow = currentLocation.startsWith('/response-');
              final homeRoute = isResponseFlow ? '/response-dashboard' : '/user-home';
              if (currentLocation != homeRoute) {
                router.go(homeRoute);
                return;
              }

              final now = DateTime.now();
              final isSecondBackPress = _lastBackPressedAt != null &&
                  now.difference(_lastBackPressedAt!) <= const Duration(seconds: 2);
              if (isSecondBackPress) {
                SystemNavigator.pop();
                return;
              }

              _lastBackPressedAt = now;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Press back again to exit'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: child!,
          );
        },
      ),
    );
  }
}

/// Navigation configuration using GoRouter
///
/// Routes:
/// - /splash: Splash screen (checks login state, auto-navigates)
/// - /login: Login screen (User or Response Team)
/// - /signup: Signup screen
/// - /user-home: User home screen (checks emergency status)
/// - /chatbot: Emergency chatbot screen (saves to local storage)
/// - /response-dashboard: Response Team dashboard (reads from local storage)
/// - /emergency-detail: Emergency detail screen (updates status in storage)
final GoRouter _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    // Splash Screen
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    // Authentication Screens
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignupScreen(),
    ),
    // User Screens
    GoRoute(
      path: '/user-home',
      builder: (context, state) => const UserHomeScreen(),
    ),
    GoRoute(
      path: '/chatbot',
      builder: (context, state) => const ChatbotScreen(),
    ),
    // Response Team Screens
    GoRoute(
      path: '/response-dashboard',
      builder: (context, state) => const ResponseDashboardScreen(),
    ),
    GoRoute(
      path: '/emergency-detail',
      builder: (context, state) {
        final emergency = state.extra as Map<String, dynamic>;
        return EmergencyDetailScreen(emergency: emergency);
      },
    ),
    // NEW FEATURE: Emergency History (User)
    GoRoute(
      path: '/emergency-history',
      builder: (context, state) => const EmergencyHistoryScreen(),
    ),
    // NEW FEATURE: Response History (Response Team)
    GoRoute(
      path: '/response-history',
      builder: (context, state) => const ResponseHistoryScreen(),
    ),
    // NEW FEATURE: Emergency Chat (User ↔ Response Team)
    GoRoute(
      path: '/emergency-chat/:emergencyId',
      builder: (context, state) {
        final emergencyId = state.pathParameters['emergencyId']!;
        return EmergencyChatScreen(emergencyId: emergencyId);
      },
    ),
    // NEW FEATURE: Response Team Chat
    GoRoute(
      path: '/response-chat/:emergencyId',
      builder: (context, state) {
        final emergencyId = state.pathParameters['emergencyId']!;
        return ResponseChatScreen(emergencyId: emergencyId);
      },
    ),
    // OFFLINE SOS FEATURE: Emergency Support Teams
    GoRoute(
      path: '/emergency-support',
      builder: (context, state) => const EmergencySupportScreen(),
    ),
    // OFFLINE SOS FEATURE: Emergency Contacts
    GoRoute(
      path: '/emergency-contacts',
      builder: (context, state) => const EmergencyContactsScreen(),
    ),
    // OFFLINE SOS FEATURE: Call Log
    GoRoute(
      path: '/call-log',
      builder: (context, state) => const CallLogScreen(),
    ),
    // OFFLINE SAFE-ZONE MODULE: Safe Zones & Shelters
    GoRoute(
      path: '/safe-zones',
      builder: (context, state) => const SafeZoneScreen(),
    ),
    // Settings Screen
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/account-information',
      builder: (context, state) => const AccountInformationScreen(),
    ),
    GoRoute(
      path: '/change-password',
      builder: (context, state) => const ChangePasswordScreen(),
    ),
    // Help & Support
    GoRoute(
      path: '/help-support',
      builder: (context, state) => const HelpSupportScreen(),
    ),
    // Legal
    GoRoute(
      path: '/terms',
      builder: (context, state) => const TermsScreen(),
    ),
    GoRoute(
      path: '/privacy',
      builder: (context, state) => const PrivacyScreen(),
    ),
    // Onboarding (first-time)
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    // Emergency mode (simplified UI)
    GoRoute(
      path: '/emergency-mode',
      builder: (context, state) => const EmergencyModeScreen(),
    ),
    // Disaster alerts / news
    GoRoute(
      path: '/alerts',
      builder: (context, state) => const AlertsScreen(),
    ),
    // MODULE 2: Email confirmation callback (for Supabase email verification)
    GoRoute(
      path: '/auth/callback',
      builder: (context, state) => const EmailConfirmationScreen(),
    ),
  ],
);
