import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../services/language_service.dart';
import '../../services/storage_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/bottom_nav_bar.dart';

/// Settings Screen - User preferences and app settings
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _textColor = Color(0xFF2C2C2C);

  final LanguageService _languageService = LanguageService();
  final StorageService _storageService = StorageService();
  String _currentLanguage = 'en';
  bool _notificationsEnabled = true;
  bool _locationEnabled = true;
  bool _soundEnabled = true;
  String _lastSyncText = 'Never';
  late EmergencyProvider _emergencyProvider;

  bool get _isUrdu => _currentLanguage == 'ur';
  String _tr(String en, String ur) => _isUrdu ? ur : en;

  @override
  void initState() {
    super.initState();
    _emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
    // Defer loading to after first frame to avoid app pausing on route (e.g. web + SharedPreferences).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSettings();
    });
  }

  Future<void> _loadSettings() async {
    try {
      final language = await _languageService.getCurrentLanguage();
      final lastSync = await _storageService.getLastSyncTime();
      if (!mounted) return;
      setState(() {
        _currentLanguage = language;
        if (lastSync != null) {
          final now = DateTime.now();
          final diff = now.difference(lastSync);
          if (diff.inMinutes < 1) {
            _lastSyncText = language == 'ur' ? 'ابھی ابھی' : 'Just now';
          } else if (diff.inMinutes < 60) {
            _lastSyncText = language == 'ur'
                ? '${diff.inMinutes} منٹ پہلے'
                : '${diff.inMinutes} min ago';
          } else if (diff.inHours < 24) {
            _lastSyncText = language == 'ur'
                ? '${diff.inHours} گھنٹے پہلے'
                : '${diff.inHours} hours ago';
          } else {
            _lastSyncText = language == 'ur'
                ? '${diff.inDays} دن پہلے'
                : '${diff.inDays} days ago';
          }
        } else {
          _lastSyncText = language == 'ur' ? 'کبھی نہیں' : 'Never';
        }
      });
    } catch (_) {
      // Ignore so Settings still shows with defaults; avoids debugger pause on error.
      if (mounted) setState(() {});
    }
  }

  Future<void> _changeLanguage(String language) async {
    await _languageService.setLanguage(language);
    if (mounted) {
      setState(() => _currentLanguage = language);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(language == 'ur' ? 'زبان تبدیل ہو گئی' : 'Language changed'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                _primaryColor,
                _secondaryColor,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _secondaryColor.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon:
                        Icon(MdiIcons.arrowLeft, color: Colors.white, size: 24),
                    onPressed: () => context.go('/user-home'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _tr('Settings', 'ترتیبات'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            fontSize: 22,
                          ),
                        ),
                        Text(
                          _tr('Manage your preferences',
                              'اپنی ترجیحات کا انتظام کریں'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildProfileTopCard(authProvider),
              const SizedBox(height: 14),
              _buildPremiumCard(),
              const SizedBox(height: 18),
              _buildGroupHeader(_tr('Account Settings', 'اکاؤنٹ سیٹنگز')),
              const SizedBox(height: 8),
              _buildSettingsGroup(
                children: [
                  _buildGroupTile(
                    icon: MdiIcons.accountOutline,
                    title: _tr('Account Information', 'اکاؤنٹ معلومات'),
                    onTap: () => context.go('/account-information'),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.keyVariant,
                    title: _tr('Change Password', 'پاس ورڈ تبدیل کریں'),
                    onTap: () => context.go('/change-password'),
                    isLast: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildGroupHeader(_tr('Settings', 'ترتیبات')),
              const SizedBox(height: 8),
              _buildSettingsGroup(
                children: [
                  _buildGroupTile(
                    icon: MdiIcons.translate,
                    title: _tr('Language', 'زبان'),
                    trailing: _buildLanguageSelector(),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.bellOutline,
                    title: _tr('Notifications', 'اطلاعات'),
                    trailing: Switch(
                      value: _notificationsEnabled,
                      onChanged: (value) =>
                          setState(() => _notificationsEnabled = value),
                      activeThumbColor: _primaryColor,
                      activeTrackColor: _primaryColor.withValues(alpha: 0.35),
                    ),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.mapMarkerOutline,
                    title: _tr('Location Services', 'مقام کی خدمات'),
                    trailing: Switch(
                      value: _locationEnabled,
                      onChanged: (value) =>
                          setState(() => _locationEnabled = value),
                      activeThumbColor: _primaryColor,
                      activeTrackColor: _primaryColor.withValues(alpha: 0.35),
                    ),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.volumeHigh,
                    title: _tr('Sound & Vibration', 'آواز اور وائبریشن'),
                    trailing: Switch(
                      value: _soundEnabled,
                      onChanged: (value) =>
                          setState(() => _soundEnabled = value),
                      activeThumbColor: _primaryColor,
                      activeTrackColor: _primaryColor.withValues(alpha: 0.35),
                    ),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.helpCircleOutline,
                    title: _tr('Help & Support', 'مدد اور معاونت'),
                    onTap: () => context.go('/help-support'),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.informationOutline,
                    title: _tr('About', 'تعارف'),
                    onTap: () => _showAboutDialog(context),
                    isLast: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSettingsGroup(
                children: [
                  _buildGroupTile(
                    icon: MdiIcons.cloudSync,
                    title:
                        '${_tr('Last synced', 'آخری مطابقت')}: $_lastSyncText',
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.shieldCheck,
                    title: _tr('Privacy Policy', 'رازداری کی پالیسی'),
                    onTap: () => context.go('/privacy'),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.fileDocument,
                    title: _tr('Terms of Service', 'سروس کی شرائط'),
                    onTap: () => context.go('/terms'),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.alertCircle,
                    title: _tr('Emergency mode', 'ایمرجنسی موڈ'),
                    onTap: () => context.go('/emergency-mode'),
                  ),
                  _buildGroupTile(
                    icon: MdiIcons.newspaper,
                    title: _tr('Disaster alerts', 'ڈیزاسٹر الرٹس'),
                    onTap: () => context.go('/alerts'),
                    isLast: true,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _buildLogoutButton(context, authProvider),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: '/settings'),
    );
  }

  Widget _buildProfileTopCard(AuthProvider authProvider) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _secondaryColor.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: _primaryColor.withValues(alpha: 0.12),
            child: Icon(MdiIcons.account, color: _primaryColor, size: 25),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  authProvider.userName ?? _tr('User', 'صارف'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  authProvider.userEmail ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: _textColor.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: () => context.go('/account-information'),
            style: FilledButton.styleFrom(
              backgroundColor: _primaryColor.withValues(alpha: 0.14),
              foregroundColor: _primaryColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text(_tr('Edit', 'ترمیم')),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_primaryColor, _secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _secondaryColor.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(MdiIcons.crownOutline, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr('Safety Account', 'سیفٹی اکاؤنٹ'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  _tr('Manage your emergency preferences',
                      'اپنی ایمرجنسی ترجیحات کا نظم کریں'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        color: _textColor.withValues(alpha: 0.66),
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildSettingsGroup({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _secondaryColor.withValues(alpha: 0.14)),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildGroupTile({
    required IconData icon,
    required String title,
    Widget? trailing,
    VoidCallback? onTap,
    bool isLast = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.vertical(
          top: isLast ? Radius.zero : const Radius.circular(0),
          bottom: isLast ? const Radius.circular(16) : Radius.zero,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : Border(
                    bottom: BorderSide(
                      color: _secondaryColor.withValues(alpha: 0.11),
                    ),
                  ),
          ),
          child: Row(
            children: [
              Icon(icon, color: _textColor.withValues(alpha: 0.84), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _textColor,
                  ),
                ),
              ),
              if (trailing != null)
                trailing
              else if (onTap != null)
                Icon(
                  MdiIcons.chevronRight,
                  color: _textColor.withValues(alpha: 0.5),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _secondaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: DropdownButton<String>(
        value: _currentLanguage,
        underline: const SizedBox(),
        icon: Icon(MdiIcons.chevronDown, color: _primaryColor, size: 20),
        items: const [
          DropdownMenuItem(
            value: 'en',
            child: Text(
              'English',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textColor,
              ),
            ),
          ),
          DropdownMenuItem(
            value: 'ur',
            child: Text(
              'اردو',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textColor,
              ),
            ),
          ),
        ],
        onChanged: (value) {
          if (value != null) _changeLanguage(value);
        },
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthProvider authProvider) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _showLogoutDialog(context, authProvider),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _secondaryColor.withValues(alpha: 0.35),
              width: 1.5,
            ),
            gradient: LinearGradient(
              colors: [
                Colors.white,
                _primaryColor.withValues(alpha: 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      _primaryColor,
                      _secondaryColor,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _secondaryColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(MdiIcons.logout, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  _tr('Logout', 'لاگ آؤٹ'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _primaryColor,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    final router = GoRouter.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_tr('Logout', 'لاگ آؤٹ')),
        content: Text(_currentLanguage == 'ur'
            ? 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟'
            : 'Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_currentLanguage == 'ur' ? 'نہیں' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                _emergencyProvider.unsubscribeFromRealtime();
                await authProvider.logout();
                if (!mounted) return;
                router.go('/login');
              } catch (e) {
                if (kDebugMode) print('Logout error: $e');
                if (!mounted) return;
                router.go('/login');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
            child: Text(_currentLanguage == 'ur' ? 'لاگ آؤٹ' : 'Logout'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(MdiIcons.informationOutline, color: _primaryColor),
            const SizedBox(width: 12),
            Text(_tr('About Disaster SOS', 'ڈیزاسٹر ایس او ایس کے بارے میں')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Disaster SOS',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _tr('Version 1.0.0', 'ورژن 1.0.0'),
              style: TextStyle(
                fontSize: 14,
                color: _textColor.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _tr(
                'Emergency response application for quick assistance during disasters and emergencies.',
                'آفات اور ہنگامی حالات میں فوری مدد کے لیے ایمرجنسی رسپانس ایپلیکیشن۔',
              ),
              style: TextStyle(
                fontSize: 14,
                color: _textColor.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_tr('Close', 'بند کریں')),
          ),
        ],
      ),
    );
  }
}
