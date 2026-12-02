import 'package:flutter/material.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/screens/security/security_center_screen.dart';

class SecurityTipsScreen extends StatelessWidget {
  const SecurityTipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = Theme.of(context).colorScheme.surface;

    final primaryText = isDark ? Colors.white : const Color(0xFF17221D);

    final secondaryText = isDark
        ? const Color(0xFFD0D8D3)
        : const Color(0xFF526159);

    final borderColor = isDark
        ? Colors.white.withOpacity(0.12)
        : const Color(0xFFE3EAE5);

    final tips = [
      {
        'icon': Icons.lock_outline,
        'title': 'Keep your PIN private',
        'description':
            'Never share your 6-digit login PIN or 4-digit transaction PIN with anyone, including people claiming to be HYELL staff.',
      },
      {
        'icon': Icons.verified_user_outlined,
        'title': 'Never share your OTP',
        'description':
            'Your verification codes are private. Never send an OTP to another person or enter it on an unfamiliar website.',
      },
      {
        'icon': Icons.phonelink_lock_outlined,
        'title': 'Protect your phone',
        'description':
            'Use a screen lock or biometric security on your device. Avoid leaving your phone unlocked with other people.',
      },
      {
        'icon': Icons.account_balance_wallet_outlined,
        'title': 'Check transactions carefully',
        'description':
            'Always confirm the recipient, phone number, network and amount before completing a transaction.',
      },
      {
        'icon': Icons.support_agent_outlined,
        'title': 'Beware of impersonators',
        'description':
            'Be careful with suspicious messages, fake promotions and people pretending to represent HYELL. Never give anyone your security credentials.',
      },
      {
        'icon': Icons.logout_outlined,
        'title': 'Secure shared devices',
        'description':
            'If you use HYELL on a device someone else can access, remember to log out when you finish.',
      },
    ];

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: Text(
          'Security Tips',
          style: TextStyle(fontWeight: FontWeight.bold, color: primaryText),
        ),
        backgroundColor: backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryText),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
          children: [
            // Security introduction
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(isDark ? 0.22 : 0.13),
                    AppColors.primary.withOpacity(isDark ? 0.10 : 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primary.withOpacity(0.18)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🛡️', style: TextStyle(fontSize: 38)),

                  const SizedBox(height: 12),

                  Text(
                    'Your security matters',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'A few simple habits can help protect your HYELL account, personal information and funds.',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // Section heading
            Text(
              'Stay safe with these tips',
              style: TextStyle(
                color: primaryText,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            // Security tips
            ...tips.map((tip) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        tip['icon'] as IconData,
                        color: AppColors.primary,
                        size: 23,
                      ),
                    ),

                    const SizedBox(width: 13),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tip['title'] as String,
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            tip['description'] as String,
                            style: TextStyle(
                              color: secondaryText,
                              fontSize: 13,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 12),

            // Security Center section
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withOpacity(0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manage your account security',
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 7),

                  Text(
                    'Change your PINs, manage biometric login and review your security settings.',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SecurityCenterScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.shield_outlined),
                      label: const Text('Open Security Center'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
