import 'package:flutter/material.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';

class AboutHyellScreen extends StatelessWidget {
  const AboutHyellScreen({super.key});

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

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: Text(
          'About HYELL',
          style: TextStyle(color: primaryText, fontWeight: FontWeight.bold),
        ),
        backgroundColor: backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryText),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 15, 20, 35),
          children: [
            // HYELL branding
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(isDark ? 0.24 : 0.15),
                    AppColors.primary.withOpacity(isDark ? 0.08 : 0.04),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.primary.withOpacity(0.20)),
              ),
              child: Column(
                children: [
                  Container(
                    height: 105,
                    width: 105,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/hyell_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(height: 18),

                  Text(
                    'HYELL',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    'Innovation. Connection. Possibilities.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Technology built to make everyday life easier.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // About us
            _sectionTitle('Who we are', primaryText),

            const SizedBox(height: 10),

            _infoCard(
              cardColor: cardColor,
              borderColor: borderColor,
              child: Text(
                'HYELL is a technology brand focused on building useful digital products that make everyday tasks simpler, more accessible and convenient.\n\n'
                'Through HYELL Wallet, we are making it easier for people to purchase data, airtime and manage their everyday digital transactions from one place.\n\n'
                'We are building with a long-term vision of creating technology that serves people and connects opportunities across Africa.',
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 14,
                  height: 1.8,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // What we offer
            _sectionTitle('What you can do with HYELL Wallet', primaryText),

            const SizedBox(height: 13),

            _featureCard(
              icon: Icons.wifi_rounded,
              title: 'Affordable data',
              description:
                  'Discover and purchase available data plans across supported networks.',
              cardColor: cardColor,
              borderColor: borderColor,
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),

            _featureCard(
              icon: Icons.phone_android_rounded,
              title: 'Airtime top-up',
              description:
                  'Recharge supported mobile networks conveniently from your wallet.',
              cardColor: cardColor,
              borderColor: borderColor,
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),

            _featureCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Digital wallet',
              description:
                  'Fund your wallet using supported payment options and manage your balance.',
              cardColor: cardColor,
              borderColor: borderColor,
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),

            _featureCard(
              icon: Icons.card_giftcard_rounded,
              title: 'Referral rewards',
              description:
                  'Invite others to HYELL and enjoy eligible referral benefits.',
              cardColor: cardColor,
              borderColor: borderColor,
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),

            const SizedBox(height: 25),

            // Our vision
            _sectionTitle('Our vision', primaryText),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(isDark ? 0.13 : 0.07),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primary.withOpacity(0.22)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.rocket_launch_outlined,
                    color: AppColors.primary,
                    size: 30,
                  ),

                  const SizedBox(height: 13),

                  Text(
                    'Building beyond today.',
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 9),

                  Text(
                    'Our ambition is to grow HYELL into a technology company that creates meaningful digital solutions, expands opportunities and makes technology more accessible across Africa and beyond.',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 14,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // Closing message
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.favorite_rounded,
                    color: AppColors.primary,
                    size: 29,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Thank you for choosing HYELL',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Every user is part of our journey. Thank you for growing with us.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 15),

                  Text(
                    'HYELL © ${DateTime.now().year}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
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

  Widget _sectionTitle(String title, Color textColor) {
    return Text(
      title,
      style: TextStyle(
        color: textColor,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _infoCard({
    required Color cardColor,
    required Color borderColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }

  Widget _featureCard({
    required IconData icon,
    required String title,
    required String description,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color secondaryText,
  }) {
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
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.primary, size: 23),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  description,
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
