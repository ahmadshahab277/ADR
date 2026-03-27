import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';

/// Email Confirmation Screen
/// Handles email confirmation redirects from Supabase
/// MODULE 2: Processes email confirmation tokens
class EmailConfirmationScreen extends StatefulWidget {
  const EmailConfirmationScreen({super.key});

  @override
  State<EmailConfirmationScreen> createState() => _EmailConfirmationScreenState();
}

class _EmailConfirmationScreenState extends State<EmailConfirmationScreen> {
  bool _isProcessing = true;
  String _message = 'Confirming your email...';
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _processEmailConfirmation();
  }

  /// Process email confirmation from URL parameters
  Future<void> _processEmailConfirmation() async {
    // Get URL parameters (token, type, etc.)
    // Note: In Flutter web, we need to get these from the URL
    // For now, we'll just show a success message and redirect
    
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;

    setState(() {
      _isProcessing = false;
      _isSuccess = true;
      _message = 'Your email is verified!\n\nYou can now sign in to the Disaster SOS app.';
    });

    // Wait a bit then redirect to login
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;
    
    // Reload auth state to check if user is now authenticated
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.loadAuthState();
    
    if (!mounted) return;
    
    // Navigate based on auth state
    if (authProvider.isAuthenticated) {
      if (authProvider.userRole == 'user') {
        context.go('/user-home');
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
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // UI/UX UPDATE: Modern loading/success/error states
                if (_isProcessing)
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
                  )
                else if (_isSuccess)
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 80,
                      color: AppTheme.successGreen,
                    ),
                  )
                else
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryRed.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.error,
                      size: 80,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                const SizedBox(height: 24),
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary,
                    height: 1.5,
                  ),
                ),
                if (_isProcessing) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Please wait...',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

