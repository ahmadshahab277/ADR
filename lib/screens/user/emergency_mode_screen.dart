import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/storage_service.dart';
import '../../services/sos_call_service.dart';
import '../../theme/app_theme.dart';

/// Simplified emergency mode: big buttons, high contrast – Call, Share location, I'm safe
class EmergencyModeScreen extends StatelessWidget {
  const EmergencyModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Emergency mode'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            HapticFeedback.lightImpact();
            context.go('/user-home');
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Quick actions',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              _BigButton(
                icon: MdiIcons.phone,
                label: 'Call emergency contact',
                onTap: () async {
                  HapticFeedback.heavyImpact();
                  final contacts = await StorageService().getEmergencyContacts();
                  if (contacts.isEmpty) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Add emergency contacts in Settings.'),
                          backgroundColor: AppTheme.primaryRed,
                        ),
                      );
                    }
                    return;
                  }
                  final phone = contacts.first['phoneNumber'] as String?;
                  if (phone != null && phone.isNotEmpty && context.mounted) {
                    await SOSCallService().makeCall(phone);
                  }
                },
                color: AppTheme.primaryRed,
              ),
              const SizedBox(height: 16),
              _BigButton(
                icon: MdiIcons.mapMarker,
                label: 'Share my location',
                onTap: () {
                  HapticFeedback.heavyImpact();
                  context.go('/safe-zones');
                },
                color: AppTheme.infoBlue,
              ),
              const SizedBox(height: 16),
              _BigButton(
                icon: MdiIcons.checkCircle,
                label: "I'm safe",
                onTap: () async {
                  HapticFeedback.mediumImpact();
                  final contacts = await StorageService().getEmergencyContacts();
                  if (contacts.isEmpty) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No emergency contacts to notify.'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                    return;
                  }
                  final phone = contacts.first['phoneNumber'] as String?;
                  if (phone != null && context.mounted) {
                    final uri = Uri(
                      scheme: 'sms',
                      path: phone,
                      queryParameters: {'body': "I'm safe. (Disaster SOS)"},
                    );
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  }
                },
                color: AppTheme.successGreen,
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go('/user-home'),
                child: const Text('Back to home', style: TextStyle(color: Colors.white70)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _BigButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.white.withValues(alpha: 0.9), size: 28),
            ],
          ),
        ),
      ),
    );
  }
}
