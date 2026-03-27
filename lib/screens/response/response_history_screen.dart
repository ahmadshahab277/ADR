import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/emergency_provider.dart';

/// NEW FEATURE: Response Team History Screen
/// Shows all handled emergencies
class ResponseHistoryScreen extends StatelessWidget {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _textColor = Color(0xFF2C2C2C);

  const ResponseHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final emergencyProvider = Provider.of<EmergencyProvider>(context);
    final allEmergencies = emergencyProvider.emergencies;
    
    // Filter resolved emergencies
    final resolvedEmergencies = allEmergencies.where((e) => 
      (e['status'] as String? ?? '') == 'Resolved'
    ).toList();

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text('Handled Emergencies'),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/response-dashboard'),
        ),
      ),
      body: resolvedEmergencies.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No resolved emergencies',
                    style: TextStyle(
                      fontSize: 18,
                      color: _textColor.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: resolvedEmergencies.length,
              itemBuilder: (context, index) {
                final emergency = resolvedEmergencies[index];
                final type = emergency['type'] as String? ?? 'Unknown';
                final createdAt = emergency['createdAt'] as String? ?? '';

                return TweenAnimationBuilder<double>(
                  key: ValueKey('history-card-$index-$createdAt'),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 260 + (index * 45).clamp(0, 360)),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, (1 - value) * 16),
                      child: child,
                    ),
                  ),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: _secondaryColor.withValues(alpha: 0.18),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_primaryColor, _secondaryColor],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        type,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _textColor,
                        ),
                      ),
                      subtitle: Text(
                        _formatDate(createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: _textColor.withValues(alpha: 0.68),
                        ),
                      ),
                      trailing: Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: _textColor.withValues(alpha: 0.58),
                      ),
                      onTap: () {
                        context.push(
                          '/emergency-detail',
                          extra: emergency,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }
}

