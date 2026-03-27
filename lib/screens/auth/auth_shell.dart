import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Ambient animated background + inset padding for auth screens (no page scroll).
class AuthShell extends StatefulWidget {
  const AuthShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<AuthShell> createState() => _AuthShellState();
}

class _AuthShellState extends State<AuthShell> with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.brandSurface,
            Color.lerp(AppTheme.brandSurface, AppTheme.brandPrimary, 0.06) ??
                AppTheme.brandSurface,
            Color.lerp(AppTheme.brandSurface, AppTheme.brandPrimaryDeep, 0.04) ??
                AppTheme.brandSurface,
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _float,
            builder: (context, _) {
              final t = _float.value;
              final w = MediaQuery.sizeOf(context).width;
              return IgnorePointer(
                child: Stack(
                  children: [
                    Positioned(
                      top: -35 + 14 * math.sin(t * math.pi * 2),
                      right: -20 - w * 0.02,
                      child: _Blob(
                        130,
                        AppTheme.brandPrimary.withValues(alpha: 0.11),
                      ),
                    ),
                    Positioned(
                      bottom: 60 + 12 * math.cos(t * math.pi * 2),
                      left: -55,
                      child: _Blob(
                        150,
                        AppTheme.brandPrimaryDeep.withValues(alpha: 0.09),
                      ),
                    ),
                    Positioned(
                      top: 120 + 10 * math.sin((t + 0.35) * math.pi * 2),
                      left: -18,
                      child: _Blob(
                        86,
                        AppTheme.brandInk.withValues(alpha: 0.035),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob(this.size, this.color);

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
