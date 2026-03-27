import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/segmented_toggle.dart';
import 'auth_shell.dart';

const _rememberMeKey = 'login_remember_me';

/// Login — compact single-screen layout, animated shell, no page scroll.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  String _userType = 'user';

  @override
  void initState() {
    super.initState();
    _loadRememberMe();
  }

  Future<void> _loadRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _rememberMe = prefs.getBool(_rememberMeKey) ?? false);
    }
  }

  Future<void> _saveRememberMe(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, value);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final router = GoRouter.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    setState(() => _isLoading = true);
    await _saveRememberMe(_rememberMe);

    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
      if (authProvider.userRole != _userType) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(
              'This account is registered as ${authProvider.userRole == 'user' ? 'User' : 'Response Team'}. Please select the correct login type.',
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (authProvider.userRole == 'user') {
        router.go('/user-home');
      } else {
        router.go('/response-dashboard');
      }
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            authProvider.lastError ??
                'Login failed. Please check your credentials.',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppTheme.brandPrimaryDeep,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _onForgotPassword() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Forgot Password?'),
        content: const Text(
          'Password reset will be available soon. Please contact support or try logging in with your existing credentials.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _onSocialLogin(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$provider sign-in coming soon',
          style: const TextStyle(color: Colors.white),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.brandInk,
      ),
    );
  }

  static const double _cardEstHeight = 430;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.authThemeOverlay(Theme.of(context)),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: AuthShell(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final scale = (c.maxHeight / _cardEstHeight).clamp(0.74, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom + 8,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 6),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, child) => Opacity(
                              opacity: v,
                              child: Transform.translate(
                                offset: Offset(0, 10 * (1 - v)),
                                child: child,
                              ),
                            ),
                            child: Column(
                              children: [
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0.86, end: 1),
                                  duration: const Duration(milliseconds: 640),
                                  curve: Curves.elasticOut,
                                  builder: (context, s, child) =>
                                      Transform.scale(scale: s, child: child),
                                  child: _BrandMark(),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Welcome back',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 24,
                                        letterSpacing: -0.6,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Sign in to stay connected during emergencies',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        fontSize: 13,
                                        height: 1.25,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.topCenter,
                            child: Transform.scale(
                              scale: scale,
                              alignment: Alignment.topCenter,
                              child: SizedBox(
                                width: double.infinity,
                                child: _AuthGlassCard(
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                      SegmentedToggle(
                                        dense: true,
                                        selectedValue: _userType,
                                        onChanged: (value) =>
                                            setState(() => _userType = value),
                                        accentColor: AppTheme.brandPrimary,
                                        trackColor: AppTheme.surfaceWhite,
                                        options: const [
                                          SegmentOption(
                                            value: 'user',
                                            label: 'User',
                                          ),
                                          SegmentOption(
                                            value: 'response_team',
                                            label: 'Response',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      AppTextField(
                                        dense: true,
                                        controller: _emailController,
                                        label: 'Email',
                                        hint: 'you@example.com',
                                        prefixIcon: Icons.alternate_email_rounded,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        validator: (value) {
                                          if (value == null ||
                                              value.isEmpty) {
                                            return 'Enter your email';
                                          }
                                          if (!value.contains('@')) {
                                            return 'Invalid email';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Password',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          TextButton(
                                            onPressed: _onForgotPassword,
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              foregroundColor:
                                                  AppTheme.brandPrimary,
                                            ),
                                            child: const Text(
                                              'Forgot?',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      AppTextField(
                                        dense: true,
                                        controller: _passwordController,
                                        hint: '••••••••',
                                        prefixIcon: Icons.lock_outline_rounded,
                                        obscureText: _obscurePassword,
                                        suffixIcon: IconButton(
                                          tooltip: _obscurePassword
                                              ? 'Show password'
                                              : 'Hide password',
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: AppTheme.brandTextSecondary,
                                            size: 20,
                                          ),
                                          onPressed: () => setState(() =>
                                              _obscurePassword =
                                                  !_obscurePassword),
                                        ),
                                        validator: (value) {
                                          if (value == null ||
                                              value.isEmpty) {
                                            return 'Enter password';
                                          }
                                          if (value.length < 6) {
                                            return 'Min 6 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 6),
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () => setState(
                                            () => _rememberMe = !_rememberMe,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Padding(
                                            padding: const EdgeInsets
                                                .symmetric(vertical: 4),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  height: 22,
                                                  width: 22,
                                                  child: Checkbox(
                                                    value: _rememberMe,
                                                    onChanged: (v) =>
                                                        setState(() =>
                                                            _rememberMe =
                                                                v ?? false),
                                                    fillColor: WidgetStateProperty
                                                        .resolveWith((states) {
                                                      if (states.contains(
                                                          WidgetState
                                                              .selected)) {
                                                        return AppTheme
                                                            .brandPrimary;
                                                      }
                                                      return null;
                                                    }),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    materialTapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        5,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  'Remember this device',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                        fontSize: 13,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      PrimaryButton(
                                        label: 'Sign in',
                                        icon: Icons.login_rounded,
                                        onPressed:
                                            _isLoading ? null : _handleLogin,
                                        isLoading: _isLoading,
                                        height: 48,
                                        backgroundColor: AppTheme.brandPrimary,
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Divider(
                                              height: 1,
                                              color: AppTheme.brandDivider,
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets
                                                .symmetric(horizontal: 10),
                                            child: Text(
                                              'or continue',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    fontSize: 11,
                                                    letterSpacing: 0.2,
                                                  ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Divider(
                                              height: 1,
                                              color: AppTheme.brandDivider,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          _SocialChip(
                                            icon: Icons.g_mobiledata_rounded,
                                            label: 'Google',
                                            onTap: () =>
                                                _onSocialLogin('Google'),
                                          ),
                                          const SizedBox(width: 10),
                                          _SocialChip(
                                            icon: Icons.apple,
                                            label: 'Apple',
                                            onTap: () =>
                                                _onSocialLogin('Apple'),
                                          ),
                                          const SizedBox(width: 10),
                                          _SocialChip(
                                            icon: Icons.facebook,
                                            label: 'Meta',
                                            onTap: () =>
                                                _onSocialLogin('Facebook'),
                                          ),
                                        ],
                                      ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6, top: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'New here? ',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(fontSize: 13),
                                ),
                                TextButton(
                                  onPressed: () => context.go('/signup'),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    foregroundColor: AppTheme.brandPrimary,
                                    textStyle: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  child: const Text('Create account'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppTheme.brandGradient,
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandPrimary.withValues(alpha: 0.32),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/splash_logo.png',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _AuthGlassCard extends StatelessWidget {
  const _AuthGlassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shadowColor: AppTheme.brandInk.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.brandInk.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brandPrimary.withValues(alpha: 0.06),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: child,
        ),
      ),
    );
  }
}

class _SocialChip extends StatelessWidget {
  const _SocialChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppTheme.brandPrimary.withValues(alpha: 0.12),
        highlightColor: AppTheme.brandPrimary.withValues(alpha: 0.06),
        child: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.brandDivider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: AppTheme.brandTextSecondary),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.brandInk.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
