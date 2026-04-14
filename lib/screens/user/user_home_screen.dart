import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:location/location.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../providers/auth_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../services/storage_service.dart';
import '../../services/language_service.dart';
import '../../services/offline_service.dart';
import '../../services/sos_call_service.dart';
import '../../services/news_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/bottom_nav_bar.dart';

/// User Home Screen – professional dashboard layout with Material Design Icons
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final StorageService _storageService = StorageService();
  final LanguageService _languageService = LanguageService();
  final OfflineService _offlineService = OfflineService();
  final SOSCallService _sosCallService = SOSCallService();
  final NewsService _newsService = NewsService();
  final Location _location = Location();

  Map<String, dynamic>? _activeEmergencyTicket;
  String _emergencyStatus = '';
  int? _etaMinutes;
  DateTime? _etaSetAt;
  String _currentLanguage = 'en';
  bool _isOffline = false;
  bool _isSendingSos = false;
  late Future<List<Map<String, String>>> _dailyUpdatesFuture;
  late Future<_EnvironmentInfo?> _environmentFuture;
  bool get _isUrdu => _currentLanguage == 'ur';
  String _tr(String en, String ur) => _isUrdu ? ur : en;

  // Shake detection for SOS
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  DateTime? _lastShakeTime;
  DateTime? _shakeStartTime;
  DateTime? _lastStrongShakeSignalTime;
  bool _isShakeCountdownActive = false;
  Timer? _statusPollingTimer;

  @override
  void initState() {
    super.initState();
    _loadEmergencyStatus();
    _startStatusPolling();
    _loadLanguage();
    _checkOfflineStatus();
    _processOfflineEmergencies();
    _startShakeDetection();
    _dailyUpdatesFuture = _newsService.fetchDailyUpdates(limit: 3);
    _environmentFuture = _loadEnvironmentInfo();
  }

  @override
  void dispose() {
    _statusPollingTimer?.cancel();
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadLanguage() async {
    try {
      final language = await _languageService.getCurrentLanguage();
      if (mounted) setState(() => _currentLanguage = language);
    } catch (_) {
      if (mounted) setState(() => _currentLanguage = 'en');
    }
  }

  Future<void> _checkOfflineStatus() async {
    final isOffline = await _offlineService.isOffline();
    if (mounted) setState(() => _isOffline = isOffline);
  }

  Future<void> _processOfflineEmergencies() async {
    if (!_isOffline) {
      final count = await _offlineService.processOfflineEmergencies();
      if (count > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isUrdu
                ? '$count آف لائن ایمرجنسی کامیابی سے بھیج دی گئی'
                : '$count offline emergency(ies) sent successfully'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    }
  }

  Future<_EnvironmentInfo?> _loadEnvironmentInfo() async {
    try {
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
      }
      if (!serviceEnabled) return null;

      var permission = await _location.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await _location.requestPermission();
      }
      if (permission != PermissionStatus.granted &&
          permission != PermissionStatus.grantedLimited) {
        return null;
      }

      final loc = await _location.getLocation().timeout(
            const Duration(seconds: 10),
          );
      final lat = loc.latitude;
      final lon = loc.longitude;
      if (lat == null || lon == null) return null;

      final weatherUri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m&timezone=auto',
      );
      final reverseUri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lon&accept-language=en',
      );

      final weatherRes = await http.get(weatherUri).timeout(
            const Duration(seconds: 10),
          );
      final reverseRes = await http.get(
        reverseUri,
        headers: const {'User-Agent': 'DisasterSOSApp/1.0'},
      ).timeout(
        const Duration(seconds: 10),
      );

      if (weatherRes.statusCode != 200 || reverseRes.statusCode != 200) {
        return null;
      }

      final weatherData = jsonDecode(weatherRes.body) as Map<String, dynamic>;
      final reverseData = jsonDecode(reverseRes.body) as Map<String, dynamic>;
      final current = weatherData['current'] as Map<String, dynamic>?;
      final tempNum = current?['temperature_2m'];
      final address = reverseData['address'] as Map<String, dynamic>?;

      final city = (address?['city'] ??
              address?['town'] ??
              address?['village'] ??
              address?['state_district'] ??
              address?['state'] ??
              '')
          .toString();
      final area = (address?['suburb'] ??
              address?['neighbourhood'] ??
              address?['city_district'] ??
              address?['quarter'] ??
              address?['road'] ??
              '')
          .toString();

      if (tempNum == null || city.isEmpty) return null;

      final temperatureC = (tempNum as num).round();
      return _EnvironmentInfo(
        city: city,
        area: area.isEmpty ? _tr('Current area', 'موجودہ علاقہ') : area,
        temperatureC: temperatureC,
      );
    } catch (_) {
      return null;
    }
  }

  void _startShakeDetection() {
    // Sensors on web/desktop can emit continuous errors and degrade UI responsiveness.
    // Keep shake-to-SOS enabled only on mobile platforms.
    if (kIsWeb) return;

    _accelerometerSubscription = accelerometerEvents.listen((event) {
      // Normalize acceleration to g-force
      final gX = event.x / 9.81;
      final gY = event.y / 9.81;
      final gZ = event.z / 9.81;
      final gForce = math.sqrt(gX * gX + gY * gY + gZ * gZ);

      // Require sustained shaking for 2 seconds to avoid accidental triggers.
      const shakeThreshold = 2.7;
      const holdDuration = Duration(seconds: 2);
      const shakeGapTolerance = Duration(milliseconds: 350);

      if (gForce > shakeThreshold) {
        final now = DateTime.now();
        _lastStrongShakeSignalTime = now;
        _shakeStartTime ??= now;

        final inCooldown = _lastShakeTime != null &&
            now.difference(_lastShakeTime!) <
                const Duration(seconds: 4);
        if (!inCooldown &&
            _shakeStartTime != null &&
            now.difference(_shakeStartTime!) >= holdDuration &&
            !_isShakeCountdownActive &&
            mounted &&
            !_isSendingSos) {
          _lastShakeTime = now;
          _shakeStartTime = null;
          _lastStrongShakeSignalTime = null;
          _showShakeSosCountdown();
        }
      } else {
        final now = DateTime.now();
        if (_lastStrongShakeSignalTime != null &&
            now.difference(_lastStrongShakeSignalTime!) > shakeGapTolerance) {
          _shakeStartTime = null;
          _lastStrongShakeSignalTime = null;
        }
      }
    }, onError: (error) {
      if (kDebugMode) {
        print('Accelerometer stream error: $error');
      }
      _accelerometerSubscription?.cancel();
      _accelerometerSubscription = null;
    });
  }

  Future<void> _loadEmergencyStatus() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final emergencyProvider =
        Provider.of<EmergencyProvider>(context, listen: false);

    if (authProvider.userId == null) return;

    await emergencyProvider.loadUserLatestEmergency(authProvider.userId!);
    final latestEmergency = emergencyProvider.userLatestEmergency;
    final activeTicket =
        await _storageService.getActiveEmergencyTicket(authProvider.userId!);

    if (latestEmergency != null) {
      final etaMinutes = latestEmergency['etaMinutes'] as int?;
      final etaSetAtStr = latestEmergency['etaSetAt'] as String?;
      if (etaMinutes != null && etaSetAtStr != null && mounted) {
        setState(() {
          _etaMinutes = etaMinutes;
          _etaSetAt = DateTime.parse(etaSetAtStr);
        });
      } else if (mounted) {
        setState(() {
          _etaMinutes = null;
          _etaSetAt = null;
        });
      }
    }

    if (mounted) {
      setState(() {
        _activeEmergencyTicket = activeTicket;
        if (activeTicket != null) {
          _emergencyStatus =
              activeTicket['status'] as String? ?? _tr('Waiting for Response', 'جواب کا انتظار');
        } else {
          _emergencyStatus = '';
        }
      });
    }
  }

  void _startStatusPolling() {
    _statusPollingTimer?.cancel();
    _statusPollingTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      _loadEmergencyStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final emergencyProvider = Provider.of<EmergencyProvider>(context);
    final theme = Theme.of(context);

    final latestEmergency = emergencyProvider.userLatestEmergency;
    final status = latestEmergency?['status'] as String?;
    final isAccepted = status == 'Accepted' || status == 'On the Way';
    final isResolved = status == 'Resolved' || status == 'Cancelled';
    final canCancel = status == 'Sent' || status == 'Pending';
    final emergencyId = latestEmergency?['id'] as String?;
    final userName = authProvider.userName ?? 'User';

    return Scaffold(
      backgroundColor: AppTheme.brandSurface,
      extendBody: true,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCurvedHeader(
                      context,
                      theme,
                      userName,
                      hasActiveEmergency: _activeEmergencyTicket != null,
                    ),
                    Transform.translate(
                      offset: const Offset(0, -32),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildOverlappingSummaryCard(context, theme),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSOSPanicButton(
                            context,
                            authProvider,
                            emergencyProvider,
                          ),
                          const SizedBox(height: 20),
                          _buildEnvironmentSection(theme),
                          const SizedBox(height: 18),
                          if (_activeEmergencyTicket != null)
                            _buildStatusBanner(_emergencyStatus),
                          if (_etaSetAt != null &&
                              _etaMinutes != null &&
                              (status == 'Accepted' || status == 'On the Way'))
                            _buildETABanner(),
                          if (isAccepted &&
                              !isResolved &&
                              _activeEmergencyTicket == null)
                            _buildOnTheWayBanner(),
                          if (_activeEmergencyTicket != null ||
                              (_etaSetAt != null && _etaMinutes != null) ||
                              (isAccepted &&
                                  !isResolved &&
                                  _activeEmergencyTicket == null))
                            const SizedBox(height: 16),
                          _buildSectionHeader(
                            context,
                            title: 'Quick access',
                          ),
                          const SizedBox(height: 12),
                          _buildQuickAccessStrip(context),
                          const SizedBox(height: 24),
                          _buildSectionHeader(
                            context,
                            title: 'Emergency chat',
                          ),
                          const SizedBox(height: 12),
                          _buildFeaturedEmergencyChatCard(context),
                          if (canCancel && emergencyId != null) ...[
                            const SizedBox(height: 16),
                            _buildCancelEmergencyTile(
                              context,
                              emergencyId,
                              emergencyProvider,
                            ),
                          ],
                          const SizedBox(height: 24),
                          _buildSosUpdatesSection(
                            context,
                            theme,
                            onSeeAll: () => context.go('/alerts'),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomCTA(context),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: '/user-home'),
    );
  }

  List<_ServiceItem> _quickAccessList(BuildContext context) {
    return [
      _ServiceItem(MdiIcons.hospitalBox, _tr('Support', 'مدد'), AppTheme.brandPrimary,
          () => context.go('/emergency-support')),
      _ServiceItem(MdiIcons.mapMarker, _tr('Safe Zones', 'محفوظ مقامات'), AppTheme.brandPrimaryDeep,
          () => context.go('/safe-zones')),
      _ServiceItem(MdiIcons.history, _tr('History', 'تاریخچہ'), AppTheme.brandPrimary,
          () => context.go('/emergency-history')),
      _ServiceItem(MdiIcons.accountGroup, _tr('Contacts', 'رابطے'), AppTheme.brandPrimaryDeep,
          () => context.go('/emergency-contacts')),
      _ServiceItem(MdiIcons.phoneInTalk, _tr('Call log', 'کال لاگ'), AppTheme.brandPrimary,
          () => context.go('/call-log')),
    ];
  }

  String _initialFromName(String name) {
    final t = name.trim();
    if (t.isEmpty) return 'U';
    return t[0].toUpperCase();
  }

  String _formatHeaderDate() {
    final d = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  int _weekdayStripIndex(DateTime d) =>
      d.weekday == DateTime.sunday ? 0 : d.weekday;

  Widget _buildCurvedHeader(
    BuildContext context,
    ThemeData theme,
    String userName, {
    required bool hasActiveEmergency,
  }) {
    final initial = _initialFromName(userName);

    return ClipPath(
      clipper: _HomeHeaderCurveClipper(),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              AppTheme.brandPrimary,
              AppTheme.brandPrimaryDeep,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brandPrimary.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 52),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      _formatHeaderDate(),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (_isOffline)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(MdiIcons.wifiOff, size: 14, color: AppTheme.brandInk),
                            const SizedBox(width: 4),
                            const Text(
                              'Offline',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.brandInk,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (hasActiveEmergency)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(MdiIcons.fire, size: 14, color: Colors.white),
                            const SizedBox(width: 4),
                            const Text(
                              '1',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    Material(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        icon: Icon(
                          MdiIcons.magnify,
                          color: Colors.white,
                          size: 22,
                        ),
                        onPressed: () => context.go('/alerts'),
                        tooltip: _tr('Alerts', 'الرٹس'),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.45),
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.25),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _isOffline
                                  ? Colors.amber
                                  : AppTheme.successGreen,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 4),
                    Material(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        icon: Icon(
                          MdiIcons.logout,
                          color: Colors.white,
                          size: 22,
                        ),
                        onPressed: () async {
                          if (!mounted) return;
                          final router = GoRouter.of(context);
                          try {
                            Provider.of<EmergencyProvider>(context,
                                    listen: false)
                                .unsubscribeFromRealtime();
                            await Provider.of<AuthProvider>(context,
                                    listen: false)
                                .logout();
                            if (mounted) router.go('/login');
                          } catch (e) {
                            if (kDebugMode) print('Logout error: $e');
                            if (mounted) router.go('/login');
                          }
                        },
                        tooltip: _tr('Logout', 'لاگ آؤٹ'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  _tr('Hello, $userName!', 'ہیلو، $userName!'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    fontSize: 26,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _tr('Disaster SOS · Emergency response', 'ڈیزاسٹر ایس او ایس · ہنگامی رسپانس'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlappingSummaryCard(
    BuildContext context,
    ThemeData theme,
  ) {
    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppTheme.brandInk.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brandPrimaryDeep.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: CircularProgressIndicator(
                      value: 1,
                      strokeWidth: 5,
                      backgroundColor:
                          AppTheme.brandPrimary.withValues(alpha: 0.12),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.successGreen,
                      ),
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AppTheme.brandPrimary,
                          AppTheme.brandPrimaryDeep,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.brandPrimary.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(
                      MdiIcons.shieldCheck,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ready for emergencies',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.brandInk,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _smallSummaryChip(
                        icon: _isOffline ? MdiIcons.wifiOff : MdiIcons.shieldCheck,
                        label: _isOffline ? _tr('Offline mode', 'آف لائن موڈ') : _tr('Connected', 'منسلک'),
                        foreground: _isOffline
                            ? AppTheme.brandInk
                            : AppTheme.brandPrimaryDeep,
                        background: _isOffline
                            ? Colors.amber.withValues(alpha: 0.25)
                            : AppTheme.brandPrimary.withValues(alpha: 0.12),
                      ),
                      _smallSummaryChip(
                        icon: MdiIcons.account,
                        label: _tr('User', 'صارف'),
                        foreground: AppTheme.brandPrimaryDeep,
                        background:
                            AppTheme.brandPrimaryDeep.withValues(alpha: 0.1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallSummaryChip({
    required IconData icon,
    required String label,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    VoidCallback? onSeeAll,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                AppTheme.brandPrimary,
                AppTheme.brandPrimaryDeep,
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.brandInk,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
          ),
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: AppTheme.brandPrimary,
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            child: Text(_tr('See all', 'سب دیکھیں')),
          ),
      ],
    );
  }

  Widget _buildEnvironmentSection(ThemeData theme) {
    return FutureBuilder<_EnvironmentInfo?>(
      future: _environmentFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final isLoading = snapshot.connectionState != ConnectionState.done;

        return Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.brandPrimary.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brandInk.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 3,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppTheme.brandPrimary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _tr('Environment', 'ماحول'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppTheme.brandInk,
                      fontWeight: FontWeight.w800,
                      fontSize: 26,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'NEW',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF3FF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 48,
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.brandPrimary,
                                  ),
                                ),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data != null
                                      ? '${data.temperatureC}°C'
                                      : '--°C',
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2A60C9),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _tr('Live temperature', 'درجہ حرارت'),
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: AppTheme.brandTextSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF8F1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 48,
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.brandPrimaryDeep,
                                  ),
                                ),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      MdiIcons.mapMarker,
                                      size: 15,
                                      color: AppTheme.brandPrimary,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        data?.city ??
                                            _tr('Location off', 'مقام بند'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0D9A66),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  data != null
                                      ? '${data.area} · ${_tr('GPS active', 'جی پی ایس فعال')}'
                                      : _tr(
                                          'Enable location for area details',
                                          'علاقے کی معلومات کے لیے لوکیشن آن کریں',
                                        ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.brandTextSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickAccessStrip(BuildContext context) {
    final items = _quickAccessList(context);
    return SizedBox(
      height: 118,
      child: PageView.builder(
        controller: PageController(viewportFraction: 0.30),
        padEnds: false,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final item = items[i];
          return Padding(
            padding: EdgeInsets.only(
              right: i == items.length - 1 ? 0 : 12,
            ),
            child: _buildQuickAccessTile(item),
          );
        },
      ),
    );
  }

  Widget _buildQuickAccessTile(_ServiceItem item) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: item.color.withValues(alpha: 0.18),
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brandInk.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              const Spacer(),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _tr('Open', 'کھولیں'),
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.brandTextSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedEmergencyChatCard(BuildContext context) {
    final title = _languageService.getLocalizedString(
      'start_emergency_chat',
      _currentLanguage,
    );
    const labels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final todayIdx = _weekdayStripIndex(DateTime.now());

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      elevation: 0,
      child: InkWell(
        onTap: () => context.go('/chatbot'),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppTheme.brandInk.withValues(alpha: 0.06),
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brandInk.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                '🆘',
                style: TextStyle(fontSize: 44),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandInk,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _tr('Report an emergency and get help fast', 'ایمرجنسی رپورٹ کریں اور فوری مدد حاصل کریں'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.brandTextSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final selected = i == todayIdx;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Container(
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppTheme.brandPrimary
                                : Colors.transparent,
                            width: 2,
                          ),
                          color: selected
                              ? AppTheme.brandPrimary.withValues(alpha: 0.08)
                              : null,
                        ),
                        child: Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppTheme.brandPrimaryDeep
                                : AppTheme.brandTextSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSOSPanicButton(
    BuildContext context,
    AuthProvider authProvider,
    EmergencyProvider emergencyProvider,
  ) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: _isSendingSos
            ? null
            : () =>
                _showSOSConfirmDialog(context, authProvider, emergencyProvider),
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              colors: [
                AppTheme.brandPrimary,
                AppTheme.brandPrimaryDeep,
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brandPrimaryDeep.withValues(alpha: 0.32),
                blurRadius: 18,
                offset: const Offset(0, 8),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Row(
            children: [
              if (_isSendingSos)
                const SizedBox(
                  width: 34,
                  height: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              else
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.28),
                        Colors.white.withValues(alpha: 0.12),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.56),
                      width: 1.8,
                    ),
                  ),
                  child: Icon(
                    MdiIcons.alertCircle,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isSendingSos
                          ? _tr('Sending alert...', 'الرٹ بھیجا جا رہا ہے...')
                          : _tr('SOS – One tap alert', 'SOS – ایک ٹیپ الرٹ'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isSendingSos
                          ? _tr(
                              'Please wait while we notify responders',
                              'براہ کرم انتظار کریں، رسپانڈرز کو اطلاع دی جا رہی ہے',
                            )
                          : _tr(
                              'Fast emergency trigger with your location',
                              'لوکیشن کے ساتھ فوری ایمرجنسی ٹرگر',
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                MdiIcons.chevronRight,
                color: Colors.white.withValues(alpha: 0.86),
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSOSConfirmDialog(
    BuildContext context,
    AuthProvider authProvider,
    EmergencyProvider emergencyProvider,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(MdiIcons.alertCircle, color: AppTheme.brandPrimary, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(_tr('Send SOS alert?', 'SOS الرٹ بھیجیں؟'))),
          ],
        ),
        content: Text(
          _tr(
            'Your current location will be sent to the response team and they will be notified immediately. Continue?',
            'آپ کا موجودہ مقام رسپانس ٹیم کو بھیجا جائے گا اور انہیں فوری اطلاع دی جائے گی۔ جاری رکھیں؟',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_tr('Cancel', 'منسوخ')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _sendSOSAlert(
                context,
                authProvider,
                emergencyProvider,
                fromShake: true,
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.brandPrimaryDeep,
              foregroundColor: Colors.white,
            ),
            child: Text(_tr('Send SOS', 'SOS بھیجیں')),
          ),
        ],
      ),
    );
  }

  Future<void> _sendSOSAlert(
    BuildContext context,
    AuthProvider authProvider,
    EmergencyProvider emergencyProvider, {
    bool fromShake = false,
  }) async {
    if (authProvider.userId == null || !mounted) return;

    setState(() => _isSendingSos = true);

    double lat = 0.0;
    double lng = 0.0;
    String? locationError;

    try {
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) serviceEnabled = await _location.requestService();
      if (serviceEnabled) {
        var permission = await _location.hasPermission();
        if (permission == PermissionStatus.denied) {
          permission = await _location.requestPermission();
        }
        if (permission == PermissionStatus.granted ||
            permission == PermissionStatus.grantedLimited) {
          final loc = await _location.getLocation().timeout(
                const Duration(seconds: 10),
                onTimeout: () => throw Exception('Location timeout'),
              );
          lat = loc.latitude ?? 0.0;
          lng = loc.longitude ?? 0.0;
        } else {
          locationError = 'Location permission denied';
        }
      } else {
        locationError = 'Location service disabled';
      }
    } catch (e) {
      if (kDebugMode) print('SOS location error: $e');
      locationError = e.toString();
    }

    final success = await emergencyProvider.addEmergency(
      userId: authProvider.userId!,
      emergencyType: fromShake ? 'Shake SOS Panic' : 'SOS Panic',
      latitude: lat,
      longitude: lng,
      message: fromShake
          ? 'SOS alert triggered by phone shake gesture.'
          : 'SOS alert – one tap panic button.',
      priority: 'High',
    );

    if (!mounted) return;
    setState(() => _isSendingSos = false);

    if (success) {
      HapticFeedback.mediumImpact();
      await _storageService.setLastSyncTime(DateTime.now());
      await emergencyProvider.loadUserLatestEmergency(authProvider.userId!);
      _loadEmergencyStatus();
      if (locationError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr(
              fromShake
                  ? 'Shake alert sent to response team. Location unavailable – $locationError'
                  : 'Alert sent. Location unavailable – $locationError',
              fromShake
                  ? 'فون ہلانے والا الرٹ رسپانس ٹیم کو بھیج دیا گیا۔ مقام دستیاب نہیں – $locationError'
                  : 'الرٹ بھیج دیا گیا۔ مقام دستیاب نہیں – $locationError',
            )),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr(
              fromShake
                  ? 'Shake alert sent. Response team notified.'
                  : 'SOS alert sent. Response team notified.',
              fromShake
                  ? 'فون ہلانے والا الرٹ بھیج دیا گیا۔ رسپانس ٹیم کو اطلاع دے دی گئی۔'
                  : 'SOS الرٹ بھیج دیا گیا۔ رسپانس ٹیم کو اطلاع دے دی گئی۔',
            )),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
      // Notify response team and also notify personal emergency contacts via SMS.
      await _sendSosSmsToContacts(lat, lng);
      if (fromShake) {
        await _forceCallPrimaryContact(context);
      } else {
        _showCallContactsOption(context);
      }
    } else {
      _showSMSFallbackDialog(context, lat, lng);
    }
  }

  Future<void> _forceCallPrimaryContact(BuildContext context) async {
    try {
      final contacts = await _storageService.getEmergencyContacts();
      if (!context.mounted) return;
      if (contacts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _tr(
                'Shake SOS sent. Add an emergency contact for auto-calling.',
                'شیک SOS بھیج دیا گیا۔ خودکار کال کے لیے ایمرجنسی رابطہ شامل کریں۔',
              ),
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final phone = contacts.first['phoneNumber'] as String?;
      if (phone == null || phone.trim().isEmpty) return;
      await _sosCallService.makeCall(phone.trim());
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              'Calling your primary emergency contact now.',
              'اب آپ کے پہلے ایمرجنسی رابطے کو کال کی جا رہی ہے۔',
            ),
          ),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Force call on shake SOS failed: $e');
      }
    }
  }

  void _showSMSFallbackDialog(BuildContext context, double lat, double lng) {
    _storageService.getEmergencyContacts().then((list) {
      if (!context.mounted || list.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr(
                  'Failed to send alert. Add emergency contacts or try Emergency Chat.',
                  'الرٹ بھیجنے میں ناکامی۔ ایمرجنسی رابطے شامل کریں یا ایمرجنسی چیٹ آزمائیں۔')),
              backgroundColor: AppTheme.brandPrimary,
            ),
          );
        }
        return;
      }
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(_tr('Send SMS instead?', 'اس کے بجائے SMS بھیجیں؟')),
          content: Text(
            _tr(
              'The app couldn\'t reach the server. Send an SMS to your first emergency contact with "SOS" and your location?',
              'ایپ سرور تک نہیں پہنچ سکی۔ کیا پہلے ایمرجنسی رابطے کو "SOS" اور اپنا مقام SMS کریں؟',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_tr('No', 'نہیں')),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final phone = list.first['phoneNumber'] as String?;
                if (phone == null || phone.isEmpty) return;
                final body = lat != 0 || lng != 0
                    ? 'SOS - My location: $lat, $lng (Disaster SOS)'
                    : 'SOS - I need help (Disaster SOS)';
                final uri = Uri(
                  scheme: 'sms',
                  path: phone,
                  queryParameters: {'body': body},
                );
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.brandPrimary,
                foregroundColor: Colors.white,
              ),
              child: Text(_tr('Send SMS', 'SMS بھیجیں')),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _sendSosSmsToContacts(double lat, double lng) async {
    try {
      final contacts = await _storageService.getEmergencyContacts();
      if (contacts.isEmpty) return;

      final mapsLink = (lat != 0.0 || lng != 0.0)
          ? 'https://www.google.com/maps?q=$lat,$lng'
          : null;

      final body = mapsLink != null
          ? 'SOS - I need help. My location: $lat, $lng\n$mapsLink\n\nSent from Disaster SOS'
          : 'SOS - I need help.\n\nSent from Disaster SOS';

      for (final contact in contacts) {
        final phone = contact['phoneNumber'] as String?;
        if (phone == null || phone.isEmpty) continue;
        final uri = Uri(
          scheme: 'sms',
          path: phone,
          queryParameters: {'body': body},
        );
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending SOS SMS to contacts: $e');
      }
    }
  }

  void _showCallContactsOption(BuildContext context) {
    final contacts = _storageService.getEmergencyContacts();
    contacts.then((list) {
      if (!context.mounted || list.isEmpty) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(_tr('Call emergency contact?', 'ایمرجنسی رابطے کو کال کریں؟')),
          content: Text(
            _tr(
              'You have ${list.length} emergency contact(s). Call the first one now?',
              'آپ کے پاس ${list.length} ایمرجنسی رابطے ہیں۔ کیا پہلے رابطے کو ابھی کال کریں؟',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_tr('No', 'نہیں')),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                final phone = list.first['phoneNumber'] as String?;
                if (phone != null && phone.isNotEmpty) {
                  _sosCallService.makeCall(phone);
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.brandPrimary,
                foregroundColor: Colors.white,
              ),
              child: Text(_tr('Call', 'کال کریں')),
            ),
          ],
        ),
      );
    });
  }

  void _showShakeSosCountdown() {
    _isShakeCountdownActive = true;
    int secondsRemaining = 1;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final emergencyProvider =
        Provider.of<EmergencyProvider>(context, listen: false);

    Timer? timer;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            timer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              if (!mounted) {
                t.cancel();
                return;
              }
              if (secondsRemaining <= 1) {
                t.cancel();
                Navigator.pop(ctx);
                _isShakeCountdownActive = false;
                _sendSOSAlert(
                  context,
                  authProvider,
                  emergencyProvider,
                  fromShake: true,
                );
              } else {
                setState(() {
                  secondsRemaining--;
                });
              }
            });

            return AlertDialog(
              title: Text(_tr('Shake detected', 'فون ہلنے کا پتہ چلا')),
              content: Text(
                _tr(
                  'Shake held for 2 seconds. Sending SOS alert now.\n\nTap Cancel quickly if this was accidental.',
                  '2 سیکنڈ تک فون ہلایا گیا۔ SOS الرٹ اب بھیجا جا رہا ہے۔\n\nاگر غلطی سے ہوا ہے تو فوراً منسوخ پر ٹیپ کریں۔',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    timer?.cancel();
                    _isShakeCountdownActive = false;
                    Navigator.pop(ctx);
                  },
                  child: Text(_tr('Cancel', 'منسوخ')),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      _isShakeCountdownActive = false;
      timer?.cancel();
    });
  }

  Widget _buildCancelEmergencyTile(
    BuildContext context,
    String emergencyId,
    EmergencyProvider emergencyProvider,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _showCancelDialog(context, emergencyId, emergencyProvider),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.brandPrimary.withValues(alpha: 0.3),
              width: 1.5,
            ),
            gradient: LinearGradient(
              colors: [
                Colors.white,
                AppTheme.brandPrimary.withValues(alpha: 0.05),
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
                      AppTheme.brandPrimary,
                      AppTheme.brandPrimaryDeep,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.brandPrimary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child:
                    Icon(MdiIcons.closeCircle, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  _languageService.getLocalizedString(
                      'cancel_emergency', _currentLanguage),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandPrimary,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSosUpdatesSection(
    BuildContext context,
    ThemeData theme, {
    VoidCallback? onSeeAll,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionHeader(
          context,
          title: _tr('Today\'s SOS updates', 'آج کی SOS اپڈیٹس'),
          onSeeAll: onSeeAll,
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Map<String, String>>>(
          future: _dailyUpdatesFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
              );
            }

            final updates = snapshot.data!;
            return Column(
              children: updates
                  .map(
                    (u) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.brandPrimary.withValues(alpha: 0.18),
                            width: 1.2,
                          ),
                          gradient: LinearGradient(
                            colors: [
                              Colors.white,
                              AppTheme.brandPrimary.withValues(alpha: 0.04),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppTheme.brandPrimary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.warning_amber_rounded,
                                color: AppTheme.brandPrimaryDeep,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    u['title'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.brandInk,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    u['location'] ?? '',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.brandTextSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _severityColor(u['severity'] ?? 'Green')
                                              .withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          u['severity'] ?? 'Green',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: _severityColor(u['severity'] ?? 'Green'),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${u['time'] ?? ''} · ${u['source'] ?? ''}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.brandTextSecondary
                                                .withValues(alpha: 0.9),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Color _severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'red':
        return Colors.red;
      case 'orange':
        return Colors.orange;
      case 'yellow':
        return Colors.amber.shade700;
      default:
        return Colors.green;
    }
  }

  Widget _buildStatusBanner(String status) {
    final color = _getStatusColor(status);
    return _BannerTile(
      icon: MdiIcons.informationOutline,
      message: _getStatusText(status),
      color: color,
    );
  }

  Widget _buildETABanner() {
    return _BannerTile(
      icon: MdiIcons.carSide,
      color: AppTheme.brandPrimaryDeep,
      child: _ETACountdown(etaSetAt: _etaSetAt!, initialMinutes: _etaMinutes!),
    );
  }

  Widget _buildOnTheWayBanner() {
    return _BannerTile(
      icon: MdiIcons.checkCircle,
      message: 'Response team is on the way',
      color: AppTheme.successGreen,
      textColor: Colors.green.shade800,
    );
  }

  Widget _buildBottomCTA(BuildContext context) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 11, sigmaY: 11),
            child: Material(
              color: AppTheme.brandPrimary.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(999),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.go('/chatbot'),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 320),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.32),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        MdiIcons.chatOutline,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          _languageService.getLocalizedString(
                            'start_emergency_chat',
                            _currentLanguage,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Waiting for Response':
        return AppTheme.brandPrimary;
      case 'Responder Connected':
        return Colors.orange;
      case 'Resolved':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'Waiting for Response':
        return 'Emergency active – waiting for response';
      case 'Responder Connected':
        return 'Responder connected';
      case 'Resolved':
        return 'Emergency resolved';
      default:
        return 'Status: $status';
    }
  }

  void _showCancelDialog(
    BuildContext context,
    String emergencyId,
    EmergencyProvider emergencyProvider,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_languageService.getLocalizedString(
            'cancel_emergency', _currentLanguage)),
        content: Text(
          _currentLanguage == 'ur'
              ? 'کیا آپ واقعی اس ایمرجنسی کو منسوخ کرنا چاہتے ہیں؟'
              : 'Are you sure you want to cancel this emergency?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_currentLanguage == 'ur' ? 'نہیں' : 'No'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success =
                  await emergencyProvider.cancelEmergency(emergencyId);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? (_currentLanguage == 'ur'
                            ? 'ایمرجنسی کامیابی سے منسوخ ہو گئی'
                            : 'Emergency cancelled')
                        : (_currentLanguage == 'ur'
                            ? 'خرابی'
                            : 'Error cancelling'),
                  ),
                  backgroundColor:
                      success ? AppTheme.successGreen : AppTheme.brandPrimary,
                ),
              );
              if (success) _loadEmergencyStatus();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandPrimary,
              foregroundColor: Colors.white,
            ),
            child: Text(
                _currentLanguage == 'ur' ? 'ہاں، منسوخ کریں' : 'Yes, Cancel'),
          ),
        ],
      ),
    );
  }
}

/// Curved bottom edge for the home header (concave dip).
class _HomeHeaderCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 32);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height + 14,
      size.width,
      size.height - 32,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _HomeHeaderCurveClipper oldClipper) => false;
}

class _ServiceItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  _ServiceItem(this.icon, this.label, this.color, this.onTap);
}

class _EnvironmentInfo {
  final String city;
  final String area;
  final int temperatureC;

  const _EnvironmentInfo({
    required this.city,
    required this.area,
    required this.temperatureC,
  });
}

class _BannerTile extends StatelessWidget {
  final IconData icon;
  final String? message;
  final Widget? child;
  final Color color;
  final Color? textColor;

  const _BannerTile({
    required this.icon,
    this.message,
    this.child,
    required this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = textColor ?? color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.15),
              color.withValues(alpha: 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: effectiveColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: child ??
                  Text(
                    message!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: effectiveColor,
                      letterSpacing: 0.2,
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ETACountdown extends StatefulWidget {
  final DateTime etaSetAt;
  final int initialMinutes;

  const _ETACountdown({required this.etaSetAt, required this.initialMinutes});

  @override
  State<_ETACountdown> createState() => _ETACountdownState();
}

class _ETACountdownState extends State<_ETACountdown> {
  int _remainingMinutes = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      _updateCountdown();
    });
  }

  void _updateCountdown() {
    final now = DateTime.now();
    final elapsed = now.difference(widget.etaSetAt).inMinutes;
    final remaining = widget.initialMinutes - elapsed;
    setState(() => _remainingMinutes = remaining > 0 ? remaining : 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = AppTheme.brandPrimaryDeep;
    if (_remainingMinutes <= 0) {
      return const Text(
        'Team arriving soon...',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: accent,
        ),
      );
    }
    return Text(
      'Arriving in $_remainingMinutes ${_remainingMinutes == 1 ? 'min' : 'mins'}',
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: accent,
      ),
    );
  }
}
