import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Secondary Button - Outlined style for secondary actions
/// UI/UX UPDATE: Clean outlined button with consistent styling
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? borderColor;
  final double? height;

  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.borderColor,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final color = borderColor ?? AppTheme.primaryRed;
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: height ?? 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        border: Border.all(
          color: onPressed == null
              ? AppTheme.textDisabled
              : color,
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingXL),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: onPressed == null ? AppTheme.textDisabled : color,
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: onPressed == null ? AppTheme.textDisabled : color,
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
