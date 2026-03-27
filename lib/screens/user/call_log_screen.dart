import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/storage_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/empty_state_widget.dart';

/// Call Log Screen
/// OFFLINE SOS FEATURE: Displays history of SOS calls made
/// Shows emergency type, phone number, and timestamp
class CallLogScreen extends StatefulWidget {
  const CallLogScreen({super.key});

  @override
  State<CallLogScreen> createState() => _CallLogScreenState();
}

class _CallLogScreenState extends State<CallLogScreen> {
  final StorageService _storageService = StorageService();
  List<Map<String, dynamic>> _callLogs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCallLogs();
  }

  /// OFFLINE SOS FEATURE: Load call logs from storage
  Future<void> _loadCallLogs() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      final logs = await _storageService.getCallLogs().timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          return <Map<String, dynamic>>[];
        },
      );
      
      if (mounted) {
        setState(() {
          _callLogs = logs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _callLogs = [];
          _isLoading = false;
        });
        
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading call logs: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// OFFLINE SOS FEATURE: Clear all call logs
  Future<void> _clearLogs() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Call Log'),
        content: const Text('Are you sure you want to clear all call logs?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await _storageService.clearCallLogs();
      if (mounted) {
        if (success) {
          _loadCallLogs();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Call logs cleared'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error clearing logs'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Format timestamp for display
  String _formatTimestamp(String timestampStr) {
    try {
      final timestamp = DateTime.parse(timestampStr);
      final now = DateTime.now();
      final difference = now.difference(timestamp);

      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes} minutes ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours} hours ago';
      } else {
        return '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
      }
    } catch (e) {
      return timestampStr;
    }
  }

  /// Get icon for emergency type
  IconData _getEmergencyIcon(String type) {
    switch (type.toLowerCase()) {
      case 'fire':
        return Icons.local_fire_department;
      case 'medical':
        return Icons.medical_services;
      case 'crime':
        return Icons.local_police;
      case 'flood':
        return Icons.water_drop;
      case 'accident':
        return Icons.car_crash;
      default:
        return Icons.phone;
    }
  }

  /// Get color for emergency type
  Color _getEmergencyColor(String type) {
    switch (type.toLowerCase()) {
      case 'fire':
        return Colors.red;
      case 'medical':
        return Colors.blue;
      case 'crime':
        return Colors.blue[900]!;
      case 'flood':
        return Colors.cyan;
      case 'accident':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Call Log'),
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/user-home'),
        ),
        actions: [
          if (_callLogs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _clearLogs,
              tooltip: 'Clear All',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
              ),
            )
          : _callLogs.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.history,
                  title: 'No call history',
                  description: 'SOS calls will appear here',
                )
              : RefreshIndicator(
                  onRefresh: _loadCallLogs,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _callLogs.length,
                    itemBuilder: (context, index) {
                      final log = _callLogs[index];
                      final emergencyType = log['emergencyType'] as String;
                      final phoneNumber = log['phoneNumber'] as String;
                      final timestamp = log['timestamp'] as String;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _getEmergencyColor(emergencyType).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              _getEmergencyIcon(emergencyType),
                              color: _getEmergencyColor(emergencyType),
                            ),
                          ),
                          title: Text(
                            emergencyType,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(phoneNumber),
                              const SizedBox(height: 4),
                              Text(
                                _formatTimestamp(timestamp),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                          trailing: Icon(
                            Icons.phone,
                            color: Colors.green[700],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

