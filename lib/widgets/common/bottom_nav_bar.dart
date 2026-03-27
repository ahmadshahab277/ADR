import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import '../../services/language_service.dart';

/// Bottom Navigation Bar - Reusable navigation bar for main screens
class BottomNavBar extends StatefulWidget {
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _surfaceColor = Color(0xFFF3F4F4);
  static const Color _textColor = Color(0xFF2C2C2C);

  final String currentRoute;

  const BottomNavBar({
    super.key,
    required this.currentRoute,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  final LanguageService _languageService = LanguageService();
  String _currentLanguage = 'en';

  bool get _isUrdu => _currentLanguage == 'ur';
  String _tr(String en, String ur) => _isUrdu ? ur : en;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    try {
      final lang = await _languageService.getCurrentLanguage();
      if (!mounted) return;
      setState(() => _currentLanguage = lang);
    } catch (_) {
      // Keep default English when language storage isn't available.
      if (!mounted) return;
      setState(() => _currentLanguage = 'en');
    }
  }

  @override
  Widget build(BuildContext context) {
    int currentIndex = 0;

    if (widget.currentRoute == '/user-home') {
      currentIndex = 0;
    } else if (widget.currentRoute == '/emergency-contacts') {
      currentIndex = 1;
    } else if (widget.currentRoute == '/safe-zones') {
      currentIndex = 2;
    } else if (widget.currentRoute == '/settings') {
      currentIndex = 3;
    }

    return SafeArea(
      top: false,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: BottomNavBar._textColor.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(34),
                border: Border.all(
                  color: BottomNavBar._surfaceColor.withValues(alpha: 0.22),
                ),
                boxShadow: [
                  BoxShadow(
                    color: BottomNavBar._textColor.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    context,
                    icon: MdiIcons.homeVariantOutline,
                    label: _tr('Home', 'ہوم'),
                    index: 0,
                    currentIndex: currentIndex,
                    route: '/user-home',
                  ),
                  _buildNavItem(
                    context,
                    icon: MdiIcons.accountGroupOutline,
                    label: _tr('Contacts', 'رابطے'),
                    index: 1,
                    currentIndex: currentIndex,
                    route: '/emergency-contacts',
                  ),
                  _buildNavItem(
                    context,
                    icon: MdiIcons.mapMarkerRadiusOutline,
                    label: _tr('Safe Zone', 'محفوظ مقام'),
                    index: 2,
                    currentIndex: currentIndex,
                    route: '/safe-zones',
                  ),
                  _buildNavItem(
                    context,
                    icon: MdiIcons.cogOutline,
                    label: _tr('Settings', 'ترتیبات'),
                    index: 3,
                    currentIndex: currentIndex,
                    route: '/settings',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int index,
    required int currentIndex,
    required String route,
  }) {
    final isSelected = index == currentIndex;
    return Expanded(
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              if (!isSelected) {
                context.go(route);
              }
            },
            borderRadius: BorderRadius.circular(24),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                height: isSelected ? 48 : 38,
                width: isSelected ? 48 : 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [
                            BottomNavBar._primaryColor,
                            BottomNavBar._secondaryColor,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isSelected
                      ? null
                      : BottomNavBar._surfaceColor.withValues(alpha: 0.08),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: BottomNavBar._primaryColor.withValues(
                              alpha: 0.35,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icon,
                  color: isSelected
                      ? Colors.white
                      : BottomNavBar._surfaceColor.withValues(alpha: 0.86),
                  size: isSelected ? 23 : 21,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
