import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

/// In-app Privacy Policy screen
class PrivacyScreen extends StatelessWidget {
  static const Color _bgColor = Color(0xFFF3F4F4);
  static const Color _primaryColor = Color(0xFF853953);
  static const Color _secondaryColor = Color(0xFF612D53);
  static const Color _textColor = Color(0xFF2C2C2C);

  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                color: _secondaryColor.withValues(alpha: 0.28),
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
                    onPressed: () => context.go('/settings'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Privacy Policy',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            fontSize: 22,
                          ),
                        ),
                        Text(
                          'How your data is handled',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _secondaryColor.withValues(alpha: 0.2)),
              ),
              child: const Text(
              'Last updated: 2025',
              style: TextStyle(
                fontSize: 12,
                color: _textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            ),
            const SizedBox(height: 24),
            _section('1. Data we collect', 'We collect account information (email, name), location when you report an emergency, and the details you provide (emergency type, description). We may store device and app usage data for reliability and support.'),
            _section('2. How we use it', 'We use your data to provide the emergency reporting and response service, to communicate with you and with response teams, and to improve the app. We do not sell your personal data.'),
            _section('3. Sharing', 'We share emergency reports and location with response teams and, when you choose, with emergency contacts. We may share data with service providers who help us run the app, under strict confidentiality.'),
            _section('4. Security', 'We use industry-standard measures to protect your data. Data in transit is encrypted. Access to data is limited to what is needed to operate the service.'),
            _section('5. Retention', 'We retain emergency and account data as long as needed for the service and for legal or safety reasons. You may request deletion of your account and associated data subject to applicable law.'),
            _section('6. Your rights', 'Depending on your region, you may have the right to access, correct, or delete your data, or to object to certain processing. Contact us to exercise these rights.'),
            _section('7. Children', 'The app is not directed at children. We do not knowingly collect data from users under the minimum age required in their jurisdiction.'),
            const SizedBox(height: 32),
            Row(
              children: [
                Icon(MdiIcons.shieldCheck, color: _primaryColor, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Disaster SOS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _textColor,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _secondaryColor.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: _secondaryColor.withValues(alpha: 0.08),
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
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_primaryColor, _secondaryColor],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: _textColor.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}
