import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Primary Button - Main CTA with consistent styling
/// UI/UX UPDATE: Modern primary button with subtle animation
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final double? height;
  /// When set (e.g. auth burgundy), overrides [AppTheme.primaryRed].
  final Color? backgroundColor;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.height,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final fill = backgroundColor ?? AppTheme.primaryRed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: height ?? 56,
      decoration: BoxDecoration(
        color: onPressed == null || isLoading
            ? AppTheme.textDisabled
            : fill,
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        boxShadow: onPressed == null || isLoading
            ? null
            : AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingXL),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading) ...[
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                ] else if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: AppTheme.spacingM),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
