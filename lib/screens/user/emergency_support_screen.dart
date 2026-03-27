import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/sos_call_service.dart';
// OFFLINE SOS FEATURE: Pakistan emergency services data
import '../../data/emergency_services_data.dart';

/// Emergency Support Teams Screen
/// OFFLINE SOS FEATURE: Shows list of emergency services with call buttons
/// Opens phone dialer when tapped (works offline)
/// Displays all Pakistan emergency services organized by category
class EmergencySupportScreen extends StatelessWidget {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _textColor = Color(0xFF2C2C2C);

  const EmergencySupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sosService = SOSCallService();
    final allServices = SOSCallService.getAllPakistanServices();

    // Group services by category
    final Map<String, List<EmergencyService>> servicesByCategory = {};
    for (var service in allServices) {
      if (!servicesByCategory.containsKey(service.category)) {
        servicesByCategory[service.category] = [];
      }
      servicesByCategory[service.category]!.add(service);
    }

    // Category order for display
    final categoryOrder = [
      'Security',
      'Medical / Rescue',
      'Medical',
      'Fire',
      'Disaster',
      'Road',
      'Utility',
      'Women & Child',
    ];

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_primaryColor, _secondaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _secondaryColor.withValues(alpha: 0.32),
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
                          'Emergency Support - Pakistan',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            fontSize: 22,
                          ),
                        ),
                        Text(
                          'Tap and call instantly',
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
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _secondaryColor.withValues(alpha: 0.18)),
              boxShadow: [
                BoxShadow(
                  color: _secondaryColor.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_primaryColor, _secondaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.phone_in_talk, size: 32, color: Colors.white),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pakistan Emergency Services',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap to call instantly (Works offline)',
                  style: TextStyle(
                    fontSize: 14,
                    color: _textColor.withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          // Services by Category
          ...categoryOrder.where((cat) => servicesByCategory.containsKey(cat)).map((category) {
            final services = servicesByCategory[category]!;
            final categoryStyle = _categoryStyle(category);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Header
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, top: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: categoryStyle.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(categoryStyle.icon, size: 18, color: categoryStyle.color),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        category,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: categoryStyle.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _secondaryColor.withValues(alpha: 0.14)),
                    boxShadow: [
                      BoxShadow(
                        color: _secondaryColor.withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: services.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final service = entry.value;
                      return Column(
                        children: [
                          _buildServiceCard(
                            context,
                            service,
                            sosService,
                          ),
                          if (idx < services.length - 1)
                            Divider(
                              height: 1,
                              thickness: 1,
                              indent: 18,
                              endIndent: 18,
                              color: _secondaryColor.withValues(alpha: 0.12),
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            );
          }),
        ],
      ),
    );
  }

  _CategoryStyle _categoryStyle(String category) {
    switch (category) {
      case 'Security':
        return const _CategoryStyle(Icons.local_police, _primaryColor);
      case 'Medical':
      case 'Medical / Rescue':
        return const _CategoryStyle(Icons.medical_services, _secondaryColor);
      case 'Fire':
        return const _CategoryStyle(Icons.local_fire_department, _primaryColor);
      case 'Disaster':
        return const _CategoryStyle(Icons.warning_amber_rounded, _secondaryColor);
      case 'Road':
        return const _CategoryStyle(Icons.directions_car, _primaryColor);
      case 'Utility':
        return const _CategoryStyle(Icons.build, _secondaryColor);
      case 'Women & Child':
        return const _CategoryStyle(Icons.family_restroom, _primaryColor);
      default:
        return const _CategoryStyle(Icons.phone, _secondaryColor);
    }
  }

  /// OFFLINE SOS FEATURE: Build service card with call button
  Widget _buildServiceCard(
    BuildContext context,
    EmergencyService service,
    SOSCallService sosService,
  ) {
    final categoryStyle = _categoryStyle(service.category);
    final color = categoryStyle.color;
    final icon = categoryStyle.icon;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          try {
            final success = await sosService.makeCall(service.number);
            if (!success && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Unable to open phone dialer.\nPlease manually dial: ${service.number}',
                  ),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  duration: const Duration(seconds: 4),
                ),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: Please manually dial ${service.number}'),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          }
        },
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color,
                      color.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.phone, size: 16, color: color),
                        const SizedBox(width: 6),
                        Text(
                          service.number,
                          style: TextStyle(
                            fontSize: 18,
                            color: color,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    if (service.description.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        service.description,
                        style: TextStyle(
                          fontSize: 13,
                          color: _textColor.withValues(alpha: 0.68),
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.call,
                  color: _primaryColor,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryStyle {
  final IconData icon;
  final Color color;

  const _CategoryStyle(this.icon, this.color);
}

