import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/emergency_provider.dart';

/// Response Dashboard Screen
/// Shows incoming emergency requests from local storage
/// Reads from SharedPreferences via EmergencyProvider
class ResponseDashboardScreen extends StatefulWidget {
  const ResponseDashboardScreen({super.key});

  @override
  State<ResponseDashboardScreen> createState() =>
      _ResponseDashboardScreenState();
}

class _ResponseDashboardScreenState extends State<ResponseDashboardScreen> {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _textColor = Color(0xFF2C2C2C);
  late EmergencyProvider _emergencyProvider;

  @override
  void initState() {
    super.initState();
    _emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
    _initializeEmergencies();
  }

  @override
  void dispose() {
    // Clean up real-time subscriptions when leaving the screen
    try {
      _emergencyProvider.unsubscribeFromRealtime();
    } catch (e) {
      // Ignore errors during dispose
      if (kDebugMode) {
        print('Error during dispose: $e');
      }
    }
    super.dispose();
  }

  /// Initialize emergencies loading and real-time subscriptions
  Future<void> _initializeEmergencies() async {
    // Load initial emergencies
    await _loadEmergencies();

    // Subscribe to real-time updates (MODULE 2: Supabase Realtime)
    _emergencyProvider.subscribeToEmergencies();

    // Start polling as backup
    _startRefreshing();
  }

  /// Load emergencies from Supabase (or local storage fallback)
  Future<void> _loadEmergencies() async {
    await _emergencyProvider.loadAllEmergencies();

    // Debug: Print emergency count
    if (kDebugMode) {
      print(
          'Response Team: Loaded ${_emergencyProvider.emergencies.length} emergencies');
    }
  }

  /// Start auto-refreshing emergencies
  void _startRefreshing() {
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) {
        _loadEmergencies();
        _startRefreshing(); // Continue refreshing
      }
    });
  }

  Widget _buildAnalyticsSection(List<Map<String, dynamic>> emergencies) {
    final byStatus = <String, int>{};
    for (final e in emergencies) {
      final s = e['status'] as String? ?? 'Pending';
      byStatus[s] = (byStatus[s] ?? 0) + 1;
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: _bgColor,
      child: Row(
        children: [
          Expanded(
            child: _animatedStatCard(
              label: 'Total',
              value: '${emergencies.length}',
              color: _primaryColor,
              delayMs: 0,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _animatedStatCard(
              label: 'Resolved',
              value: '${byStatus['Resolved'] ?? 0}',
              color: const Color(0xFF3A8B62),
              delayMs: 80,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _animatedStatCard(
              label: 'Cancelled',
              value: '${byStatus['Cancelled'] ?? 0}',
              color: _secondaryColor,
              delayMs: 160,
            ),
          ),
        ],
      ),
    );
  }

  Widget _animatedStatCard({
    required String label,
    required String value,
    required Color color,
    required int delayMs,
  }) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('$label-$value'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, anim, child) {
        final translateY = (1 - anim) * 14;
        return Opacity(
          opacity: anim.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, translateY),
            child: child,
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x1A000000)),
        ),
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: Text(
                value,
                key: ValueKey('value-$label-$value'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: _textColor.withValues(alpha: 0.58),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final emergencyProvider = Provider.of<EmergencyProvider>(context);
    final emergencies = emergencyProvider.emergencies;

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text('Response Portal'),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false, // Remove back button
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEmergencies,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              if (!mounted) return;

              // Stop refreshing before logout
              // (The _startRefreshing loop will stop when mounted becomes false)

              // Get router reference before async operation
              final router = GoRouter.of(context);

              try {
                // Clean up real-time subscriptions before logout
                final emergencyProvider =
                    Provider.of<EmergencyProvider>(context, listen: false);
                emergencyProvider.unsubscribeFromRealtime();

                // Sign out from auth
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                await authProvider.logout();

                // Navigate to login screen using GoRouter
                if (mounted) {
                  router.go('/login');
                }
              } catch (e) {
                if (kDebugMode) {
                  print('Logout error: $e');
                }
                // If there's an error, still try to navigate
                if (mounted) {
                  router.go('/login');
                }
              }
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Column(
        children: [
          // Header Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            decoration: BoxDecoration(
              color: _primaryColor,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Incoming emergencies',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${emergencies.length} Active Requests',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Basic analytics
          _buildAnalyticsSection(emergencies),
          // Emergency List
          Expanded(
            child: emergencyProvider.isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      valueColor: const AlwaysStoppedAnimation<Color>(_primaryColor),
                      backgroundColor: _primaryColor.withValues(alpha: 0.15),
                    ),
                  )
                : emergencies.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 80,
                              color: _secondaryColor.withValues(alpha: 0.35),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'No emergencies',
                              style: TextStyle(
                                fontSize: 18,
                                color: _textColor.withValues(alpha: 0.78),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'All emergencies have been handled',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF707070),
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: _primaryColor,
                        onRefresh: _loadEmergencies,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          itemCount: emergencies.length,
                          itemBuilder: (context, index) {
                            final emergency = emergencies[index];
                            return _buildEmergencyCard(context, emergency, index);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  /// Build emergency card widget
  Widget _buildEmergencyCard(
      BuildContext context, Map<String, dynamic> emergency, int index) {
    final emergencyType = emergency['type'] as String;
    final status = emergency['status'] as String;
    final createdAt = DateTime.parse(emergency['createdAt'] as String);

    // Get color based on emergency type
    Color typeColor;
    IconData typeIcon;
    switch (emergencyType.toLowerCase()) {
      case 'fire':
        typeColor = Colors.red;
        typeIcon = Icons.local_fire_department;
        break;
      case 'medical':
        typeColor = Colors.blue;
        typeIcon = Icons.medical_services;
        break;
      case 'flood':
        typeColor = Colors.cyan;
        typeIcon = Icons.water_drop;
        break;
      case 'accident':
        typeColor = Colors.orange;
        typeIcon = Icons.car_crash;
        break;
      default:
        typeColor = Colors.grey;
        typeIcon = Icons.warning;
    }

    final badgeColor = (status == 'Pending' || status == 'Sent')
        ? _primaryColor
        : status == 'Accepted'
            ? _secondaryColor
            : const Color(0xFF3A8B62);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x16000000)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/emergency-detail', extra: emergency),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(typeIcon, color: typeColor, size: 20),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            emergencyType,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _textColor,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            emergency['message'] as String? ?? 'Emergency reported',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: _textColor.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: _getPriorityColor(
                              emergency['priority'] as String? ?? 'Medium',
                            ).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            emergency['priority'] as String? ?? 'Medium',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: _getPriorityColor(
                                emergency['priority'] as String? ?? 'Medium',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 15, color: _textColor.withValues(alpha: 0.55)),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '${(emergency['latitude'] as double).toStringAsFixed(4)}, ${(emergency['longitude'] as double).toStringAsFixed(4)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: _textColor.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                    Icon(Icons.schedule, size: 15, color: _textColor.withValues(alpha: 0.55)),
                    const SizedBox(width: 3),
                    Text(
                      _formatTimestamp(createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: _textColor.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// NEW FEATURE: Get priority color
  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  /// Format timestamp to readable string
  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }
}
