import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import '../../theme/app_theme.dart';

/// In-app Terms of Service screen
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Terms of Service'),
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/settings'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Last updated: 2025',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            _section('1. Acceptance', 'By using Disaster SOS you agree to these terms. If you do not agree, do not use the app.'),
            _section('2. Service', 'Disaster SOS provides emergency reporting and response coordination. We do not guarantee availability or response time. In an emergency, also call local emergency services (e.g. 112, 911).'),
            _section('3. Use', 'You will use the app only for lawful purposes and real emergencies. You must provide accurate information and location when reporting.'),
            _section('4. Account', 'You are responsible for keeping your account secure. Do not share your login with others.'),
            _section('5. Privacy', 'Your data is handled as described in our Privacy Policy. By using the app you consent to that processing.'),
            _section('6. Limitation', 'To the extent permitted by law, we are not liable for any loss or damage arising from use of the app or reliance on it during an emergency.'),
            _section('7. Changes', 'We may update these terms. Continued use after changes means you accept the new terms.'),
            const SizedBox(height: 32),
            Row(
              children: [
                Icon(MdiIcons.fileDocument, color: AppTheme.primaryRed, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Disaster SOS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
