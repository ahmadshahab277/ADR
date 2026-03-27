import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/emergency_provider.dart';

/// Emergency Detail Screen
/// Shows detailed information about a specific emergency
/// Allows Response Team to accept or resolve emergencies
/// Updates status in Supabase (with local storage fallback)
class EmergencyDetailScreen extends StatefulWidget {
  final Map<String, dynamic> emergency;

  const EmergencyDetailScreen({
    super.key,
    required this.emergency,
  });

  @override
  State<EmergencyDetailScreen> createState() => _EmergencyDetailScreenState();
}

class _EmergencyDetailScreenState extends State<EmergencyDetailScreen> {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);

  late Map<String, dynamic> _emergency;
  late EmergencyProvider _emergencyProvider;
  bool _hasSubscribed = false;
  
  @override
  void initState() {
    super.initState();
    _emergency = widget.emergency;
    _emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
    // Subscribe to updates after first frame (only once)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasSubscribed) {
        _hasSubscribed = true;
        _subscribeToUpdates();
      }
    });
  }
  
  void _subscribeToUpdates() {
    try {
      _emergencyProvider.subscribeToUserEmergency(_emergency['id'] as String);
      
      // Also listen to provider changes to update UI
      _emergencyProvider.addListener(_onEmergencyUpdated);
    } catch (e) {
      if (kDebugMode) {
        print('Error subscribing to updates: $e');
      }
    }
  }
  
  void _onEmergencyUpdated() {
    if (!mounted) return;
    
    try {
      // Find updated emergency in the list
      try {
        final updated = _emergencyProvider.emergencies.firstWhere(
          (e) {
            final eId = e['id']?.toString() ?? '';
            final currentId = _emergency['id']?.toString() ?? '';
            return eId == currentId;
          },
        );
        
        if (mounted) {
          setState(() {
            _emergency = Map<String, dynamic>.from(updated);
          });
        }
      } catch (e) {
        // Emergency not in list, that's OK
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error in emergency update listener: $e');
      }
    }
  }
  
  @override
  void dispose() {
    try {
      _emergencyProvider.removeListener(_onEmergencyUpdated);
      _emergencyProvider.unsubscribeFromRealtime();
    } catch (e) {
      if (kDebugMode) {
        print('Error unsubscribing: $e');
      }
    }
    super.dispose();
  }
  
  void _refreshEmergency() async {
    if (!mounted) return;
    
    try {
      await _emergencyProvider.loadAllEmergencies();
      
      // Find updated emergency - handle both UUID and timestamp IDs
      try {
        final updated = _emergencyProvider.emergencies.firstWhere(
          (e) {
            final eId = e['id']?.toString() ?? '';
            final currentId = _emergency['id']?.toString() ?? '';
            return eId == currentId;
          },
        );
        
        if (mounted) {
          setState(() {
            _emergency = Map<String, dynamic>.from(updated);
          });
        }
      } catch (e) {
        // Emergency not found in list, keep current - this is OK
        if (kDebugMode) {
          print('Emergency not found in list, keeping current data');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error refreshing emergency: $e');
        print('   Emergency ID: ${_emergency['id']}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    
    final emergencyType = _emergency['type'] as String;
    // Normalize status to handle both Supabase format and app format
    final statusRaw = _emergency['status'] as String;
    final status = _normalizeStatus(statusRaw);
    final latitude = _emergency['latitude'] as double;
    final longitude = _emergency['longitude'] as double;
    final userId = _emergency['userId'] as String;
    final emergencyId = _emergency['id'] as String;
    final createdAt = DateTime.parse(_emergency['createdAt'] as String);
    
    // Get color and icon based on emergency type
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

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text('Emergency Details'),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Emergency Type Card
            _animatedSection(
              index: 0,
              child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        typeIcon,
                        color: typeColor,
                        size: 40,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Emergency Type',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            emergencyType,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 24),
            // NEW FEATURE: Priority Section
            const Text(
              'Priority',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _animatedSection(
              index: 1,
              child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _getPriorityColor(_emergency['priority'] as String? ?? 'Medium').withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _emergency['priority'] as String? ?? 'Medium',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _getPriorityColor(_emergency['priority'] as String? ?? 'Medium'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 24),
            // NEW FEATURE: Description/Message Section
            const Text(
              'Description / Notes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _animatedSection(
              index: 2,
              child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // NEW FEATURE: Show description if available, otherwise show default message
                    Text(
                      _emergency['message'] as String? ?? 'Emergency reported',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    // NEW FEATURE: Show indicator if description is provided
                    if (_emergency['message'] != null && 
                        (_emergency['message'] as String).contains('Description:')) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.description, size: 14, color: Colors.blue[700]),
                            const SizedBox(width: 4),
                            Text(
                              'User provided description',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue[700],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            )),
            const SizedBox(height: 24),
            // Location Section
            const Text(
              'Location',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _animatedSection(
              index: 3,
              child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on, color: Colors.orange[700]),
                        const SizedBox(width: 12),
                        const Text(
                          'Coordinates',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildLocationInfo('Latitude', latitude.toStringAsFixed(6)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildLocationInfo('Longitude', longitude.toStringAsFixed(6)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 24),
            // User ID Section
            const Text(
              'User Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _animatedSection(
              index: 4,
              child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.person, color: Colors.orange[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'User ID: $userId',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 24),
            // Status Section
            const Text(
              'Status',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _animatedSection(
              index: 5,
              child: Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: Container(
                        key: ValueKey('status-$status'),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: status == 'Pending'
                              ? _primaryColor.withValues(alpha: 0.12)
                              : status == 'Accepted'
                                  ? _secondaryColor.withValues(alpha: 0.12)
                                  : Colors.green[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: status == 'Pending'
                                ? _primaryColor
                                : status == 'Accepted'
                                    ? _secondaryColor
                                    : Colors.green[700],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Created: ${_formatTimestamp(createdAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 40),
            // Action Buttons
            // NEW FEATURE: Status Timeline Section
            const SizedBox(height: 24),
            const Text(
              'Status Timeline',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _animatedSection(index: 6, child: _buildStatusTimeline(_emergency)),
            const SizedBox(height: 24),
            if (status == 'Sent' || status == 'Pending')
              _animatedSection(
                index: 7,
                child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleAccept(context, emergencyId),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle),
                      label: const Text(
                        'Accept Emergency',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleResolve(context, emergencyId),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[700],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.done_all),
                      label: const Text(
                        'Mark as Resolved',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ))
            else if (status == 'Accepted')
              // NEW FEATURE: Add "On the Way" button with ETA
              _animatedSection(
                index: 7,
                child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => _showOnTheWayDialog(context, emergencyId),
                      icon: const Icon(Icons.directions_car),
                      label: const Text(
                        'Team On the Way',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => _showResolveDialog(context, emergencyId),
                      icon: const Icon(Icons.check_circle),
                      label: const Text(
                        'Mark as Resolved',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[700],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ))
            else if (status == 'On the Way')
              _animatedSection(
                index: 7,
                child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => _handleResolve(context, emergencyId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.done_all),
                  label: const Text(
                    'Mark as Resolved',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _animatedSection({required int index, required Widget child}) {
    final clampedIndex = index.clamp(0, 10);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + (clampedIndex * 70)),
      curve: Curves.easeOutCubic,
      builder: (context, value, animatedChild) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 14),
          child: animatedChild,
        ),
      ),
      child: child,
    );
  }

  /// Build location info widget
  Widget _buildLocationInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  /// NEW FEATURE: Get priority color
  /// NEW FEATURE: Build status timeline widget
  Widget _buildStatusTimeline(Map<String, dynamic> emergency) {
    final currentStatus = emergency['status'] as String? ?? 'Sent';
    
    // Define status order
    final statusOrder = ['Sent', 'Accepted', 'On the Way', 'Resolved'];
    final statusLabels = {
      'Sent': 'Emergency Sent',
      'Accepted': 'Accepted by Team',
      'On the Way': 'Team On the Way',
      'Resolved': 'Resolved',
    };
    final statusIcons = {
      'Sent': Icons.send,
      'Accepted': Icons.check_circle_outline,
      'On the Way': Icons.directions_car,
      'Resolved': Icons.check_circle,
    };
    final statusColors = {
      'Sent': Colors.blue,
      'Accepted': Colors.orange,
      'On the Way': Colors.purple,
      'Resolved': Colors.green,
    };
    
    int currentIndex = statusOrder.indexOf(currentStatus);
    if (currentIndex == -1) currentIndex = 0;
    
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: statusOrder.asMap().entries.map((entry) {
            final index = entry.key;
            final status = entry.value;
            final isCompleted = index <= currentIndex;
            final isCurrent = index == currentIndex;
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isCompleted 
                          ? statusColors[status]!.withValues(alpha: 0.2)
                          : Colors.grey[200],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCurrent 
                            ? statusColors[status]!
                            : (isCompleted ? statusColors[status]! : Colors.grey[300]!),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      statusIcons[status],
                      color: isCompleted 
                          ? statusColors[status]
                          : Colors.grey[400],
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusLabels[status] ?? status,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                            color: isCompleted ? Colors.black87 : Colors.grey,
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Current',
                            style: TextStyle(
                              fontSize: 12,
                              color: statusColors[status],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  /// NEW FEATURE: Show "On the Way" dialog with ETA input
  void _showOnTheWayDialog(BuildContext context, String emergencyId) {
    final TextEditingController etaController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Team On the Way'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'How many minutes will it take for your team to reach the emergency location?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: etaController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minutes',
                hintText: 'e.g., 15',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.timer),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the estimated time in minutes (e.g., 15, 30, 45)',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final etaText = etaController.text.trim();
              if (etaText.isEmpty) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter the expected arrival time'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                return;
              }

              final etaMinutes = int.tryParse(etaText);
              if (etaMinutes == null || etaMinutes <= 0) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid number of minutes'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                return;
              }

              Navigator.pop(context);
              
              final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
              
              // Update status to "On the Way" with ETA
              final statusSuccess = await emergencyProvider.updateEmergencyStatus(
                emergencyId: emergencyId,
                status: 'On the Way',
                etaMinutes: etaMinutes,
              );
              
              if (context.mounted) {
                if (statusSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Team is on the way! ETA: $etaMinutes minutes'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  // Wait a bit for the update to propagate
                  await Future.delayed(const Duration(milliseconds: 500));
                  // Refresh emergency data
                  await emergencyProvider.loadAllEmergencies();
                  // Refresh the screen
                  if (context.mounted) {
                    _refreshEmergency();
                    // Don't pop - let user see the updated screen with "Mark as Resolved" button
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Error updating status'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  /// NEW FEATURE: Show resolve dialog
  void _showResolveDialog(BuildContext context, String emergencyId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Resolved'),
        content: const Text('Are you sure this emergency has been resolved?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
              final success = await emergencyProvider.updateEmergencyStatus(
                emergencyId: emergencyId,
                status: 'Resolved',
              );
              if (context.mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Emergency marked as resolved'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  context.pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Error updating status'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  /// Normalize status to app format
  String _normalizeStatus(String status) {
    switch (status.toLowerCase()) {
      case 'sent':
      case 'pending':
        return 'Sent';
      case 'accepted':
        return 'Accepted';
      case 'on_the_way':
      case 'ontheway':
        return 'On the Way';
      case 'resolved':
        return 'Resolved';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status; // Return as-is if unknown
    }
  }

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

  /// Format timestamp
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

  /// Handle accept emergency action
  /// Updates status in local storage and asks for ETA
  void _handleAccept(BuildContext context, String emergencyId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accept Emergency'),
        content: const Text('Are you sure you want to accept this emergency?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              
              // Update status in local storage
              final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
              final success = await emergencyProvider.updateEmergencyStatus(
                emergencyId: emergencyId,
                status: 'Accepted',
              );

              if (context.mounted) {
                if (success) {
                  // Wait a bit for the update to propagate
                  await Future.delayed(const Duration(milliseconds: 800));
                  // Refresh emergency data first
                  _refreshEmergency();
                  // Wait a bit more for refresh to complete
                  await Future.delayed(const Duration(milliseconds: 300));
                  // NEW FEATURE: Ask for expected arrival time
                  if (context.mounted) {
                    _showETADialog(context, emergencyId, emergencyProvider);
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Error updating emergency status'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('Accept'),
          ),
        ],
      ),
    );
  }

  /// NEW FEATURE: Show ETA input dialog
  void _showETADialog(BuildContext context, String emergencyId, EmergencyProvider emergencyProvider) {
    final TextEditingController etaController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Expected Arrival Time'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'How many minutes will it take for your team to reach the emergency location?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: etaController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minutes',
                hintText: 'e.g., 15',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.timer),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the estimated time in minutes (e.g., 15, 30, 45)',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () async {
              final etaText = etaController.text.trim();
              if (etaText.isEmpty) {
                Navigator.pop(context);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Emergency accepted (no ETA set)'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  context.pop();
                }
                return;
              }

              final etaMinutes = int.tryParse(etaText);
              if (etaMinutes == null || etaMinutes <= 0) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid number of minutes'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                return;
              }

              Navigator.pop(context);
              
              // Save ETA (this also updates the emergency in the provider)
              final success = await emergencyProvider.updateEmergencyETA(
                emergencyId: emergencyId,
                etaMinutes: etaMinutes,
              );

              if (context.mounted) {
                if (success) {
                  // Wait a bit for the update to propagate
                  await Future.delayed(const Duration(milliseconds: 800));
                  // Refresh emergency data to show updated status
                  _refreshEmergency();
                  // Wait a bit more for UI to update
                  await Future.delayed(const Duration(milliseconds: 300));
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Emergency accepted! ETA set to $etaMinutes minutes'),
                      backgroundColor: Colors.green,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  // Force rebuild to show "Team On the Way" button
                  if (mounted) {
                    setState(() {});
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Emergency accepted, but failed to set ETA'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('Set ETA'),
          ),
        ],
      ),
    );
  }

  /// Handle resolve emergency action
  /// Updates status in local storage
  void _handleResolve(BuildContext context, String emergencyId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Resolved'),
        content: const Text('Are you sure this emergency has been resolved?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              
              // Update status in local storage
              final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
              final success = await emergencyProvider.updateEmergencyStatus(
                emergencyId: emergencyId,
                status: 'Resolved',
              );

              if (context.mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Emergency marked as resolved'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  // Navigate back
                  context.pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Error updating emergency status'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }
}
