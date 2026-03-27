import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/segmented_toggle.dart';
import 'auth_shell.dart';

/// Sign up — compact single-screen layout (no page scroll), matches login polish.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = false;
  String _userType = 'user';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String _getPasswordStrength(String? password) {
    if (password == null || password.isEmpty) return '';
    int score = 0;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Za-z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) score++;
    const labels = ['Weak', 'Fair', 'Good', 'Strong'];
    return labels[score.clamp(0, 3)];
  }

  int _getPasswordStrengthLevel(String? password) {
    if (password == null || password.isEmpty) return 0;
    int score = 0;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Za-z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) score++;
    return score.clamp(0, 4);
  }

  Color _getPasswordStrengthColor(int level) {
    switch (level) {
      case 1:
        return Colors.redAccent;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.amber.shade700;
      case 4:
        return AppTheme.brandPrimaryDeep;
      default:
        return AppTheme.brandDivider;
    }
  }

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please accept the Terms & Conditions',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: AppTheme.brandPrimaryDeep,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final router = GoRouter.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    setState(() => _isLoading = true);

    final success = await authProvider.signup(
      email: _emailController.text.trim(),
      name: _nameController.text.trim(),
      password: _passwordController.text,
      role: _userType,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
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
                'Signup failed. Email may already be registered.',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppTheme.brandPrimaryDeep,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _onSocialSignup(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$provider sign-up coming soon',
          style: const TextStyle(color: Colors.white),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.brandInk,
      ),
    );
  }

  void _showTermsDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Terms & Conditions'),
        content: SingleChildScrollView(
          child: Text(
            'By creating an account, you agree to use the Disaster SOS app responsibly. '
            'You will only report genuine emergencies and provide accurate information. '
            'Misuse may result in account suspension. We may collect location data during '
            'emergency reports to assist response teams.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  static const double _cardEstHeight = 598;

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
                final scale = (c.maxHeight / _cardEstHeight).clamp(0.72, 1.0);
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
                          Row(
                            children: [
                              _RoundBackButton(
                                  onPressed: () => context.go('/login')),
                              Expanded(
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1),
                                  duration: const Duration(milliseconds: 480),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, v, child) => Opacity(
                                    opacity: v,
                                    child: Transform.translate(
                                      offset: Offset(18 * (1 - v), 0),
                                      child: child,
                                    ),
                                  ),
                                  child: Text(
                                    'Create account',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 20,
                                          letterSpacing: -0.4,
                                        ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 44),
                            ],
                          ),
                          Text(
                            'Join your community for faster help',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontSize: 12.5, height: 1.2),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.topCenter,
                            child: Transform.scale(
                              scale: scale,
                              alignment: Alignment.topCenter,
                              child: SizedBox(
                                width: double.infinity,
                                child: _SignupGlassCard(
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
                                        controller: _nameController,
                                        label: 'Full name',
                                        hint: 'Jane Doe',
                                        prefixIcon:
                                            Icons.person_outline_rounded,
                                        keyboardType: TextInputType.name,
                                        textCapitalization:
                                            TextCapitalization.words,
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Enter your name';
                                          }
                                          if (value.length < 2) {
                                            return 'Too short';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      AppTextField(
                                        dense: true,
                                        controller: _emailController,
                                        label: 'Email',
                                        hint: 'you@example.com',
                                        prefixIcon:
                                            Icons.alternate_email_rounded,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Enter email';
                                          }
                                          if (!value.contains('@')) {
                                            return 'Invalid email';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      AppTextField(
                                        dense: true,
                                        controller: _passwordController,
                                        label: 'Password',
                                        hint: 'Min 6 characters',
                                        prefixIcon: Icons.lock_outline_rounded,
                                        obscureText: _obscurePassword,
                                        onChanged: (_) => setState(() {}),
                                        suffixIcon: IconButton(
                                          tooltip: _obscurePassword
                                              ? 'Show'
                                              : 'Hide',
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
                                          if (value == null || value.isEmpty) {
                                            return 'Enter password';
                                          }
                                          if (value.length < 6) {
                                            return 'Min 6 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      _CompactStrengthIndicator(
                                        level: _getPasswordStrengthLevel(
                                          _passwordController.text,
                                        ),
                                        label: _getPasswordStrength(
                                          _passwordController.text,
                                        ),
                                        color: _getPasswordStrengthColor(
                                          _getPasswordStrengthLevel(
                                            _passwordController.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      AppTextField(
                                        dense: true,
                                        controller: _confirmPasswordController,
                                        label: 'Confirm',
                                        hint: 'Repeat password',
                                        prefixIcon:
                                            Icons.verified_user_outlined,
                                        obscureText: _obscureConfirmPassword,
                                        suffixIcon: IconButton(
                                          tooltip: _obscureConfirmPassword
                                              ? 'Show'
                                              : 'Hide',
                                          icon: Icon(
                                            _obscureConfirmPassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: AppTheme.brandTextSecondary,
                                            size: 20,
                                          ),
                                          onPressed: () => setState(() =>
                                              _obscureConfirmPassword =
                                                  !_obscureConfirmPassword),
                                        ),
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Confirm password';
                                          }
                                          if (value !=
                                              _passwordController.text) {
                                            return 'No match';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      InkWell(
                                        onTap: () => setState(() =>
                                            _acceptedTerms = !_acceptedTerms),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 2,
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              SizedBox(
                                                width: 22,
                                                height: 22,
                                                child: Checkbox(
                                                  value: _acceptedTerms,
                                                  onChanged: (v) => setState(
                                                    () => _acceptedTerms =
                                                        v ?? false,
                                                  ),
                                                  fillColor: WidgetStateProperty
                                                      .resolveWith((states) {
                                                    if (states.contains(
                                                        WidgetState.selected)) {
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
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      5,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text.rich(
                                                  TextSpan(
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium
                                                        ?.copyWith(
                                                          fontSize: 12,
                                                          height: 1.25,
                                                        ),
                                                    children: [
                                                      const TextSpan(
                                                        text: 'I agree to the ',
                                                      ),
                                                      WidgetSpan(
                                                        alignment:
                                                            PlaceholderAlignment
                                                                .baseline,
                                                        baseline: TextBaseline
                                                            .alphabetic,
                                                        child: GestureDetector(
                                                          onTap:
                                                              _showTermsDialog,
                                                          child: const Text(
                                                            'Terms',
                                                            style: TextStyle(
                                                              color: AppTheme
                                                                  .brandPrimary,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      PrimaryButton(
                                        label: 'Create account',
                                        icon: Icons.person_add_rounded,
                                        onPressed:
                                            _isLoading ? null : _handleSignup,
                                        isLoading: _isLoading,
                                        height: 48,
                                        backgroundColor: AppTheme.brandPrimary,
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Divider(
                                              height: 1,
                                              color: AppTheme.brandDivider,
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10),
                                            child: Text(
                                              'or sign up',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    fontSize: 11,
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
                                          _SignupSocialChip(
                                            icon: Icons.g_mobiledata_rounded,
                                            label: 'Google',
                                            onTap: () =>
                                                _onSocialSignup('Google'),
                                          ),
                                          const SizedBox(width: 10),
                                          _SignupSocialChip(
                                            icon: Icons.apple,
                                            label: 'Apple',
                                            onTap: () =>
                                                _onSocialSignup('Apple'),
                                          ),
                                          const SizedBox(width: 10),
                                          _SignupSocialChip(
                                            icon: Icons.facebook,
                                            label: 'Meta',
                                            onTap: () =>
                                                _onSocialSignup('Facebook'),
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
                            padding: const EdgeInsets.only(top: 4, bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Have an account? ',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(fontSize: 13),
                                ),
                                TextButton(
                                  onPressed: () => context.go('/login'),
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
                                  child: const Text('Sign in'),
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

class _RoundBackButton extends StatelessWidget {
  const _RoundBackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onPressed,
        splashColor: AppTheme.brandPrimary.withValues(alpha: 0.15),
        child: const Padding(
          padding: EdgeInsets.all(10),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppTheme.brandInk,
          ),
        ),
      ),
    );
  }
}

class _SignupGlassCard extends StatelessWidget {
  const _SignupGlassCard({required this.child});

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

class _CompactStrengthIndicator extends StatelessWidget {
  const _CompactStrengthIndicator({
    required this.level,
    required this.label,
    required this.color,
  });

  final int level;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox(height: 6);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: List.generate(4, (i) {
                final filled = i < level;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 5,
                    margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                    decoration: BoxDecoration(
                      color: filled ? color : AppTheme.brandDivider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}

class _SignupSocialChip extends StatelessWidget {
  const _SignupSocialChip({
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
