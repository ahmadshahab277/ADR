import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Segmented Toggle - Compact role selector with animated selection
/// UI/UX: Minimal segmented control for User/Response Team selection
class SegmentedToggle extends StatelessWidget {
  final String selectedValue;
  final ValueChanged<String> onChanged;
  final List<SegmentOption> options;
  final Color? accentColor;
  final Color? trackColor;
  final bool dense;

  const SegmentedToggle({
    super.key,
    required this.selectedValue,
    required this.onChanged,
    required this.options,
    this.accentColor,
    this.trackColor,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final selected = accentColor ?? AppTheme.primaryRed;
    final track = trackColor ?? AppTheme.backgroundLight;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.dividerColor,
          width: 1,
        ),
      ),
      child: Row(
        children: options.map((option) {
          final isSelected = selectedValue == option.value;
          return Expanded(
            child: _buildSegment(option, isSelected, selected),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSegment(
    SegmentOption option,
    bool isSelected,
    Color selectedColor,
  ) {
    final vPad = dense ? 6.0 : AppTheme.spacingM;
    final hPad = dense ? 10.0 : AppTheme.spacingL;
    final fontSize = dense ? 12.0 : 14.0;
    return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onChanged(option.value),
          borderRadius: BorderRadius.circular(AppTheme.radiusS),
          splashColor: selectedColor.withValues(alpha: 0.2),
          highlightColor: selectedColor.withValues(alpha: 0.08),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              vertical: vPad,
              horizontal: hPad,
            ),
            decoration: BoxDecoration(
              color: isSelected ? selectedColor : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusS),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: selectedColor.withValues(alpha: 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                ),
                child: Text(option.label),
              ),
            ),
          ),
        ),
    );
  }
}

/// Segment option model
class SegmentOption {
  final String value;
  final String label;

  const SegmentOption({
    required this.value,
    required this.label,
  });
}
