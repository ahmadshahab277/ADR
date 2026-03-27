import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// App Text Field - Styled input with consistent design
/// UI/UX UPDATE: Modern text field with proper validation styling
class AppTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final int? maxLines;
  final bool enabled;
  final TextCapitalization textCapitalization;
  /// Tighter padding and typography for compact auth layouts.
  final bool dense;

  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final fontSize = dense ? 14.0 : 16.0;
    final prefixSize = dense ? 20.0 : 24.0;
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      maxLines: maxLines,
      enabled: enabled,
      textCapitalization: textCapitalization,
      style: TextStyle(
        fontSize: fontSize,
        color: Theme.of(context).textTheme.bodyLarge?.color ??
            AppTheme.textPrimary,
      ),
      decoration: InputDecoration(
        isDense: dense,
        contentPadding: dense
            ? const EdgeInsets.symmetric(horizontal: 4, vertical: 10)
            : null,
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null
            ? Icon(
                prefixIcon,
                size: prefixSize,
                color: Theme.of(context).textTheme.bodyMedium?.color ??
                    AppTheme.textSecondary,
              )
            : null,
        suffixIcon: suffixIcon,
      ),
    );
  }
}
