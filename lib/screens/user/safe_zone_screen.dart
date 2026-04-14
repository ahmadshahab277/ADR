import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:location/location.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide DistanceCalculator;
import '../../models/safe_zone.dart';
import '../../services/language_service.dart';
import '../../services/offline_map_service.dart';
import '../../services/safe_zone_service.dart';
import '../../services/network_service.dart';
import '../../utils/distance_calculator.dart' as dist_calc;
import '../../theme/app_theme.dart';
import '../../widgets/common/bottom_nav_bar.dart';

/// Safe Zone Screen
/// OFFLINE SAFE-ZONE MODULE: Shows nearest safe locations (hospitals, shelters, mosques, schools)
/// Works completely offline with fallback to preloaded data
class SafeZoneScreen extends StatefulWidget {
  const SafeZoneScreen({super.key});

  @override
  State<SafeZoneScreen> createState() => _SafeZoneScreenState();
}

class _SafeZoneScreenState extends State<SafeZoneScreen> {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _textColor = Color(0xFF2C2C2C);

  final SafeZoneService _safeZoneService = SafeZoneService();
  final LanguageService _languageService = LanguageService();
  final NetworkService _networkService = NetworkService();
  final OfflineMapService _offlineMapService = OfflineMapService();
  final Location _location = Location();

  List<SafeZone> _filteredZones = [];
  List<SafeZone> _allZones = [];
  bool _isLoading = true;
  bool _isOnline = false;
  bool _hasOfflineFaisalabadTiles = false;
  String _selectedFilter = 'All';
  String _currentLanguage = 'en';
  double? _userLatitude;
  double? _userLongitude;
  String? _locationError;
  int _highlightedZoneIndex = 0;
  final PageController _zoneCardsController =
      PageController(viewportFraction: 0.88);

  bool get _isUrdu => _currentLanguage == 'ur';
  String _tr(String en, String ur) => _isUrdu ? ur : en;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadOfflineMapAvailability();
    _initializeLocation();
  }

  @override
  void dispose() {
    _zoneCardsController.dispose();
    super.dispose();
  }

  Future<void> _loadLanguage() async {
    try {
      final lang = await _languageService.getCurrentLanguage();
      if (!mounted) return;
      setState(() => _currentLanguage = lang);
    } catch (_) {
      if (!mounted) return;
      setState(() => _currentLanguage = 'en');
    }
  }

  Future<void> _loadOfflineMapAvailability() async {
    if (kIsWeb) return;
    final hasOfflineTiles = await _offlineMapService.hasFaisalabadOfflineTiles();
    if (!mounted) return;
    setState(() => _hasOfflineFaisalabadTiles = hasOfflineTiles);
  }

  /// OFFLINE SAFE-ZONE MODULE: Get user location and load safe zones
  Future<void> _initializeLocation() async {
    setState(() {
      _isLoading = true;
      _locationError = null;
    });

    // Refresh connectivity in background so UI does not wait.
    _refreshOnlineStatus();

    // Get user location
    try {
      // On web, location plugins can throw frequently and pause debugger.
      // Use a reliable default center and continue loading safe zones.
      if (kIsWeb) {
        setState(() {
          _locationError = _tr(
            'Using default location on web.',
            'ویب پر ڈیفالٹ مقام استعمال ہو رہا ہے۔',
          );
          _userLatitude = 24.8607;
          _userLongitude = 67.0011;
        });
        await _loadSafeZones();
        return;
      }

      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
      }

      if (serviceEnabled) {
        PermissionStatus permissionGranted = await _location.hasPermission();
        if (permissionGranted == PermissionStatus.denied) {
          permissionGranted = await _location.requestPermission();
        }

        if (permissionGranted == PermissionStatus.granted ||
            permissionGranted == PermissionStatus.grantedLimited) {
          final locationData = await _location.getLocation();
          setState(() {
            _userLatitude = locationData.latitude;
            _userLongitude = locationData.longitude;
          });
          await _loadSafeZones();
        } else {
          setState(() {
            _locationError = _tr(
              'Location permission denied. Using default location.',
              'لوکیشن کی اجازت نہیں ملی۔ ڈیفالٹ مقام استعمال ہو رہا ہے۔',
            );
            // Use default location (Karachi center)
            _userLatitude = 24.8607;
            _userLongitude = 67.0011;
          });
          await _loadSafeZones();
        }
      } else {
        setState(() {
          _locationError = _tr(
            'Location services disabled. Using default location.',
            'لوکیشن سروسز بند ہیں۔ ڈیفالٹ مقام استعمال ہو رہا ہے۔',
          );
          _userLatitude = 24.8607;
          _userLongitude = 67.0011;
        });
        await _loadSafeZones();
      }
    } catch (e) {
      setState(() {
        _locationError = _tr(
          'Error getting location: ${e.toString()}',
          'لوکیشن حاصل کرنے میں خرابی: ${e.toString()}',
        );
        _userLatitude = 24.8607;
        _userLongitude = 67.0011;
      });
      await _loadSafeZones();
    }
  }

  /// OFFLINE SAFE-ZONE MODULE: Load safe zones (hybrid: OSM when online, offline when offline)
  Future<void> _loadSafeZones() async {
    if (_userLatitude == null || _userLongitude == null) return;

    try {
      final zones = await _safeZoneService.getSafeZones(
        latitude: _userLatitude!,
        longitude: _userLongitude!,
        radiusKm: 5.0,
      );

      setState(() {
        _allZones = zones;
        _filteredZones = _applyFilterToZones(_allZones, _selectedFilter);
        if (_filteredZones.isEmpty) {
          _highlightedZoneIndex = 0;
        } else {
          _highlightedZoneIndex = _highlightedZoneIndex.clamp(
            0,
            _filteredZones.length - 1,
          );
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Apply type filter
  void _applyFilter(String type) {
    setState(() {
      _selectedFilter = type;
      _filteredZones = _applyFilterToZones(_allZones, _selectedFilter);
      if (_filteredZones.isEmpty) {
        _highlightedZoneIndex = 0;
      } else {
        _highlightedZoneIndex = _highlightedZoneIndex.clamp(
          0,
          _filteredZones.length - 1,
        );
      }
    });
  }

  List<SafeZone> _applyFilterToZones(List<SafeZone> zones, String type) {
    if (type == 'All') return List<SafeZone>.from(zones);
    final normalizedFilter = type.trim().toLowerCase();
    return zones
        .where((z) => z.type.trim().toLowerCase() == normalizedFilter)
        .toList();
  }

  Future<void> _refreshOnlineStatus() async {
    try {
      final hasInternet = await _networkService.hasInternetConnection();
      if (!mounted) return;
      setState(() => _isOnline = hasInternet);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: _bgColor,
      extendBody: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(108),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_primaryColor, _secondaryColor],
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => context.go('/user-home'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _tr('Safe Zones & Shelters', 'محفوظ مقامات اور پناہ گاہیں'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          _tr('Find nearest help quickly', 'قریب ترین مدد فوری تلاش کریں'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: Icon(_isOnline ? Icons.wifi : Icons.wifi_off, color: Colors.white),
                      onPressed: () {
                        final offlineTilesActive = !_isOnline && _hasOfflineFaisalabadTiles && !kIsWeb;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_isOnline
                                ? _tr('Online: Using OpenStreetMap data', 'آن لائن: OpenStreetMap ڈیٹا استعمال ہو رہا ہے')
                                : offlineTilesActive
                                    ? _tr('Offline: Using Faisalabad tile package', 'آف لائن: فیصل آباد ٹائل پیکیج استعمال ہو رہا ہے')
                                    : _tr('Offline: Using preloaded safe-zone data', 'آف لائن: پہلے سے موجود محفوظ مقام ڈیٹا استعمال ہو رہا ہے')),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      tooltip: _isOnline ? _tr('Online Mode', 'آن لائن موڈ') : _tr('Offline Mode', 'آف لائن موڈ'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: SizedBox(
              height: 330,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: SizedBox.expand(
                      child: _userLatitude != null && _userLongitude != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                _buildMap(),
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.38),
                                        Colors.black.withValues(alpha: 0.08),
                                        Colors.black.withValues(alpha: 0.44),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : _buildMapPlaceholder(),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.search, color: Colors.white.withValues(alpha: 0.9), size: 19),
                                const SizedBox(width: 8),
                                Text(
                                  _tr('Search safe zones', 'محفوظ مقامات تلاش کریں'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _mapTopIcon(Icons.my_location, _tr('My location', 'مقام')),
                        const SizedBox(width: 8),
                        _mapTopIcon(
                          _isOnline
                              ? Icons.wifi
                              : (_hasOfflineFaisalabadTiles && !kIsWeb
                                    ? Icons.map
                                    : Icons.wifi_off),
                          _isOnline
                              ? _tr('Online', 'آن لائن')
                              : (_hasOfflineFaisalabadTiles && !kIsWeb
                                    ? _tr('Offline Tiles', 'آف لائن ٹائلز')
                                    : _tr('Offline', 'آف لائن')),
                        ),
                      ],
                    ),
                  ),
                  if (_locationError != null)
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 62,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: Colors.white, size: 15),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _locationError!,
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_filteredZones.isNotEmpty)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: _buildMapStackCards(),
                    ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Hospital', 'Shelter', 'Mosque', 'School'].map((type) {
                  final isSelected = _selectedFilter == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(_filterLabel(type)),
                      selected: isSelected,
                      onSelected: (_) => _applyFilter(type),
                      selectedColor: _primaryColor.withValues(alpha: 0.18),
                      checkmarkColor: _primaryColor,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: isSelected ? _primaryColor : _secondaryColor.withValues(alpha: 0.26),
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.82),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: _secondaryColor.withValues(alpha: 0.1),
                    blurRadius: 18,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        valueColor: const AlwaysStoppedAnimation<Color>(_primaryColor),
                        backgroundColor: _primaryColor.withValues(alpha: 0.15),
                      ),
                    )
                  : _filteredZones.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.location_off, size: 62, color: _secondaryColor.withValues(alpha: 0.28)),
                              const SizedBox(height: 12),
                              Text(
                                _tr('No safe zones found', 'کوئی محفوظ مقام نہیں ملا'),
                                style: const TextStyle(
                                  fontSize: 27,
                                  color: _textColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _tr('Try adjusting your location or filters', 'اپنا مقام یا فلٹر تبدیل کر کے دیکھیں'),
                                style: TextStyle(
                                  fontSize: 16,
                                  color: _textColor.withValues(alpha: 0.68),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 120),
                          itemCount: _filteredZones.length,
                          cacheExtent: 500,
                          itemBuilder: (context, index) {
                            final zone = _filteredZones[index];
                            return _buildSafeZoneCard(zone);
                          },
                        ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: '/safe-zones'),
    );
  }

  Widget _mapTopIcon(IconData icon, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildMapStackCards() {
    final itemCount = _filteredZones.length > 6 ? 6 : _filteredZones.length;
    return SizedBox(
      height: 118,
      child: PageView.builder(
        controller: _zoneCardsController,
        pageSnapping: true,
        physics: const BouncingScrollPhysics(parent: PageScrollPhysics()),
        itemCount: itemCount,
        onPageChanged: (index) {
          setState(() => _highlightedZoneIndex = index);
        },
        itemBuilder: (context, index) {
          final zone = _filteredZones[index];
          final distanceLabel = zone.distance != null
              ? dist_calc.DistanceCalculator.formatDistance(zone.distance!)
              : _tr('Near you', 'آپ کے قریب');
          final isActive = index == _highlightedZoneIndex;

          return AnimatedBuilder(
            animation: _zoneCardsController,
            builder: (context, child) {
              double page = _highlightedZoneIndex.toDouble();
              if (_zoneCardsController.hasClients) {
                page = _zoneCardsController.page ?? page;
              }
              final delta = (index - page).abs().clamp(0.0, 1.0);
              final slide = (index - page) * 14;
              final dynamicScale = 1 - (delta * 0.06);
              final dynamicOpacity = (1 - (delta * 0.28)).clamp(0.65, 1.0);

              return Transform.translate(
                offset: Offset(slide, 0),
                child: Transform.scale(
                  scale: dynamicScale,
                  child: Opacity(
                    opacity: dynamicOpacity,
                    child: child,
                  ),
                ),
              );
            },
            child: AnimatedScale(
              scale: isActive ? 1 : 0.96,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                margin: EdgeInsets.only(right: index == itemCount - 1 ? 0 : 8),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: isActive ? 0.62 : 0.48),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isActive
                        ? Colors.white.withValues(alpha: 0.34)
                        : Colors.white.withValues(alpha: 0.18),
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: _primaryColor.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _primaryColor.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              zone.typeIcon,
                              style: const TextStyle(fontSize: 18),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            zone.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(0, -1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8C3CF1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _tr('Verified', 'تصدیق شدہ'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        _tinyMeta(
                          icon: Icons.near_me,
                          text: distanceLabel,
                        ),
                        const SizedBox(width: 10),
                        _tinyMeta(
                          icon: Icons.category_outlined,
                          text: zone.type,
                        ),
                        const Spacer(),
                        _tinyMeta(
                          icon: Icons.place_outlined,
                          text: _tr('Open', 'کھلا'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 30,
                      child: FilledButton(
                        onPressed: () => _showZoneDetails(zone),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF8C3CF1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(
                          _tr('Details Store', 'تفصیلات'),
                          style: const TextStyle(fontSize: 12, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tinyMeta({required IconData icon, required String text}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white.withValues(alpha: 0.76)),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.76),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  /// OFFLINE SAFE-ZONE MODULE: Build OSM map (only when online)
  Widget _buildMap() {
    if (_userLatitude == null || _userLongitude == null) {
      return _buildMapPlaceholder();
    }

    final useOfflineTiles = !_isOnline && !kIsWeb && _hasOfflineFaisalabadTiles;

    return FlutterMap(
      options: MapOptions(
        initialCenter: useOfflineTiles
            ? const LatLng(
                OfflineMapService.faisalabadLat,
                OfflineMapService.faisalabadLng,
              )
            : LatLng(_userLatitude!, _userLongitude!),
        initialZoom: 13.0,
      ),
      children: [
        TileLayer(
          urlTemplate: useOfflineTiles
              ? '${OfflineMapService.offlineTilePrefix}{z}/{x}/{y}.png'
              : 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
          subdomains: useOfflineTiles ? const <String>[] : const ['a', 'b', 'c'],
          userAgentPackageName: 'com.disaster.sos.app',
          maxZoom: 19,
          keepBuffer: 4,
        ),
        if (_filteredZones.isNotEmpty)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [
                  LatLng(_userLatitude!, _userLongitude!),
                  LatLng(
                    _filteredZones[_highlightedZoneIndex].latitude,
                    _filteredZones[_highlightedZoneIndex].longitude,
                  ),
                ],
                color: Colors.amber,
                strokeWidth: 4,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            // User location
            Marker(
              point: LatLng(_userLatitude!, _userLongitude!),
              width: 40,
              height: 40,
              child: const Icon(Icons.location_on, color: Colors.white, size: 38),
            ),
            // Safe zones
            ..._filteredZones.take(10).map((zone) {
              Color markerColor;
              switch (zone.type) {
                case 'Hospital':
                  markerColor = Colors.blue;
                  break;
                case 'Shelter':
                  markerColor = Colors.green;
                  break;
                case 'Mosque':
                  markerColor = Colors.orange;
                  break;
                case 'School':
                  markerColor = Colors.purple;
                  break;
                default:
                  markerColor = Colors.grey;
              }
              return Marker(
                point: LatLng(zone.latitude, zone.longitude),
                width: 30,
                height: 30,
                child: Icon(Icons.location_on, color: markerColor.withValues(alpha: 0.95), size: 30),
              );
            }),
          ],
        ),
      ],
    );
  }

  /// OFFLINE SAFE-ZONE MODULE: Map placeholder when offline
  Widget _buildMapPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 8),
            Text(
              _isOnline
                  ? _tr('Loading map...', 'نقشہ لوڈ ہو رہا ہے...')
                  : _tr('Map unavailable offline.\nShowing nearest safe locations.', 'آف لائن نقشہ دستیاب نہیں۔\nقریب ترین محفوظ مقامات دکھائے جا رہے ہیں۔'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// UI/UX UPDATE: Build safe zone card with modern styling
  Widget _buildSafeZoneCard(SafeZone zone) {
    Color typeColor;
    switch (zone.type) {
      case 'Hospital':
        typeColor = _primaryColor;
        break;
      case 'Shelter':
        typeColor = _secondaryColor;
        break;
      case 'Mosque':
        typeColor = _secondaryColor;
        break;
      case 'School':
        typeColor = _primaryColor;
        break;
      default:
        typeColor = _secondaryColor;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
      ),
      shadowColor: _secondaryColor.withValues(alpha: 0.1),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showZoneDetails(zone),
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        typeColor,
                        typeColor.withValues(alpha: 0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    boxShadow: [
                      BoxShadow(
                        color: typeColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      zone.typeIcon,
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        zone.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                          color: _textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: typeColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppTheme.radiusS),
                            ),
                            child: Text(
                              zone.type,
                              style: TextStyle(
                                fontSize: 12,
                                color: typeColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (zone.distance != null) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              dist_calc.DistanceCalculator.formatDistance(zone.distance!),
                              style: TextStyle(
                                fontSize: 13,
                                color: _textColor.withValues(alpha: 0.78),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (zone.address != null && zone.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.place, size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                zone.address!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _textColor.withValues(alpha: 0.7),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (zone.phone != null && zone.phone!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.phone, size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              zone.phone!,
                              style: TextStyle(
                                fontSize: 12,
                                color: _textColor.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: Colors.grey[400],
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Show safe zone details
  void _showZoneDetails(SafeZone zone) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(zone.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(zone.typeIcon, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 8),
                Text(
                  zone.type,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (zone.distance != null)
              Text('${_tr('Distance', 'فاصلہ')}: ${dist_calc.DistanceCalculator.formatDistance(zone.distance!)}'),
            if (zone.address != null && zone.address!.isNotEmpty)
              Text('${_tr('Address', 'پتہ')}: ${zone.address}'),
            if (zone.phone != null && zone.phone!.isNotEmpty)
              Text('${_tr('Phone', 'فون')}: ${zone.phone}'),
            const SizedBox(height: 8),
            Text(
              '${_tr('Source', 'ذریعہ')}: ${zone.source}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_tr('Close', 'بند کریں')),
          ),
        ],
      ),
    );
  }

  String _filterLabel(String type) {
    switch (type) {
      case 'All':
        return _tr('All', 'سب');
      case 'Hospital':
        return _tr('Hospital', 'ہسپتال');
      case 'Shelter':
        return _tr('Shelter', 'پناہ گاہ');
      case 'Mosque':
        return _tr('Mosque', 'مسجد');
      case 'School':
        return _tr('School', 'اسکول');
      default:
        return type;
    }
  }
}

