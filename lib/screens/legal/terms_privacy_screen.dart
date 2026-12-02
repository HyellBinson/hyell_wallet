import 'package:flutter/material.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';

class TermsPrivacyScreen extends StatelessWidget {
  const TermsPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
          title: Text(
            'Terms & Privacy',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: theme.brightness == Brightness.dark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            tabs: const [
              Tab(text: 'Terms of Service'),
              Tab(text: 'Privacy Policy'),
            ],
          ),
        ),
        body: const TabBarView(children: [_TermsContent(), _PrivacyContent()]),
      ),
    );
  }
}

class _TermsContent extends StatelessWidget {
  const _TermsContent();

  @override
  Widget build(BuildContext context) {
    return _LegalDocument(
      intro:
          'Welcome to HYELL Wallet. These Terms of Service govern your use of the HYELL Wallet application and its services. By creating an account or using HYELL Wallet, you agree to these terms.',
      sections: const [
        _LegalSection(
          title: '1. About HYELL Wallet',
          body:
              'HYELL Wallet is a digital platform designed to provide services including wallet transactions, airtime purchases, data subscriptions, referrals, and other services made available within the application.',
        ),
        _LegalSection(
          title: '2. Eligibility and Account Registration',
          body:
              'You must provide accurate information when registering for an account. You are responsible for maintaining the accuracy of your account information and keeping your login credentials secure. HYELL may request additional information where reasonably necessary to verify your account or comply with applicable requirements.',
        ),
        _LegalSection(
          title: '3. Account Security',
          body:
              'You are responsible for protecting your login PIN, transaction PIN, verification codes, and other authentication credentials. Do not share these details with anyone. HYELL will never ask you to disclose your PIN to resolve a transaction. Notify HYELL support promptly if you suspect unauthorized access to your account.',
        ),
        _LegalSection(
          title: '4. Wallet Funding and Transactions',
          body:
              'Wallet funding is subject to the availability of supported payment channels and their processing requirements. Transactions may be delayed by payment providers, network conditions, system maintenance, or other circumstances beyond our reasonable control. Transaction confirmations and wallet records should be checked before making a repeated payment.',
        ),
        _LegalSection(
          title: '5. Airtime and Data Purchases',
          body:
              'Airtime and data purchases are subject to the availability, pricing, network conditions, and fulfilment rules of the relevant service providers. Please confirm the phone number, network, and selected plan before submitting a purchase. Successful transactions may not be reversible once fulfilled by the relevant provider.',
        ),
        _LegalSection(
          title: '6. Failed or Pending Transactions',
          body:
              'Transactions may occasionally remain pending or fail because of network, payment, or service-provider issues. HYELL may investigate transaction records and work with its service providers to resolve confirmed discrepancies. Refunds or reversals, where applicable, will be processed after verification and in accordance with applicable requirements.',
        ),
        _LegalSection(
          title: '7. Referral Rewards and Promotions',
          body:
              'Referral rewards, promotional offers, and discounted plans are subject to their displayed eligibility conditions and availability. HYELL may investigate suspected abuse, fraudulent referrals, manipulation, or attempts to exploit promotional offers. Rewards may be withheld or revoked where abuse is reasonably established and permitted by applicable law.',
        ),
        _LegalSection(
          title: '8. Acceptable Use',
          body:
              'You must not use HYELL Wallet for unlawful activities, fraud, unauthorized access, abuse of payment systems, manipulation of promotions, or activities that threaten the platform or other users. HYELL may take proportionate action where misuse is detected, subject to applicable law.',
        ),
        _LegalSection(
          title: '9. Service Availability',
          body:
              'We aim to keep HYELL Wallet available and reliable, but uninterrupted service cannot be guaranteed. Maintenance, technical problems, network failures, payment-provider disruptions, and other events may temporarily affect access to services.',
        ),
        _LegalSection(
          title: '10. Fees and Pricing',
          body:
              'Prices, charges, and applicable fees will be displayed where available before a transaction is completed. HYELL may update service pricing and promotional offers from time to time. The price shown at the point of purchase applies subject to the transaction conditions.',
        ),
        _LegalSection(
          title: '11. Account Restriction or Termination',
          body:
              'HYELL may restrict or suspend access where reasonably necessary to investigate suspected fraud, protect users, comply with legal obligations, or protect the platform. Where legally and operationally appropriate, users may contact support to request clarification or assistance.',
        ),
        _LegalSection(
          title: '12. Limitation of Liability',
          body:
              'To the extent permitted by applicable law, HYELL is not responsible for losses arising from circumstances outside its reasonable control, including third-party network outages, payment-provider failures, incorrect information supplied by users, or unauthorized access caused by compromised user credentials. Nothing in these terms excludes liability that cannot lawfully be excluded.',
        ),
        _LegalSection(
          title: '13. Changes to These Terms',
          body:
              'We may update these Terms of Service as our services, operations, or legal requirements change. Updated terms will be made available through the application or other appropriate channels. Continued use after an update may be subject to the revised terms as permitted by law.',
        ),
        _LegalSection(
          title: '14. Contact Us',
          body:
              'For questions, complaints, or assistance relating to these terms, contact HYELL Support at hyellsupport@gmail.com or +234 9010015380.',
        ),
      ],
    );
  }
}

class _PrivacyContent extends StatelessWidget {
  const _PrivacyContent();

  @override
  Widget build(BuildContext context) {
    return _LegalDocument(
      intro:
          'This Privacy Policy explains how HYELL Wallet may collect, use, process, store, and protect information when you use our application and services.',
      sections: const [
        _LegalSection(
          title: '1. Information We Collect',
          body:
              'Depending on how you use HYELL Wallet, we may collect information such as your phone number, username, account details, profile information, transaction records, referral activity, device information, and information you provide when contacting support.',
        ),
        _LegalSection(
          title: '2. Transaction and Wallet Information',
          body:
              'We maintain transaction-related records such as deposit activity, wallet balances, airtime and data purchases, transaction statuses, reference numbers, and related operational records to provide services, investigate issues, and maintain accurate account records.',
        ),
        _LegalSection(
          title: '3. Device and Technical Information',
          body:
              'We may process technical information such as device identifiers, application version, notification tokens, and technical logs where necessary for app functionality, security, troubleshooting, and delivery of notifications.',
        ),
        _LegalSection(
          title: '4. How We Use Your Information',
          body:
              'Information may be used to create and manage accounts, provide wallet and digital services, process transactions, verify activity, deliver notifications, administer referrals and promotions, provide support, improve our application, detect fraud, and meet applicable legal obligations.',
        ),
        _LegalSection(
          title: '5. Payment and Service Providers',
          body:
              'HYELL works with third-party payment processors, telecommunications and data providers, hosting services, and technical service providers to deliver its services. Relevant information may be shared with these providers when necessary to initiate, verify, fulfil, or investigate transactions and provide requested services.',
        ),
        _LegalSection(
          title: '6. Profile Pictures',
          body:
              'If you upload a profile picture, we may process and store that image using our configured storage services to display it within your account. You should avoid uploading images containing sensitive information that you do not want displayed.',
        ),
        _LegalSection(
          title: '7. Notifications',
          body:
              'We may use device notification tokens and related technical information to send transaction alerts, account notifications, service updates, and other notifications you have enabled. You can manage notification permissions through the application settings or your device settings, where available.',
        ),
        _LegalSection(
          title: '8. Information Sharing',
          body:
              'We do not intend to sell your personal information. Information may be shared with service providers supporting HYELL operations, where necessary to provide requested services, when you authorize sharing, when required by law, or when necessary to protect users, the platform, or our legal rights.',
        ),
        _LegalSection(
          title: '9. Data Security',
          body:
              'We use technical and organizational measures intended to protect information against unauthorized access, alteration, disclosure, or loss. However, no electronic system or method of transmission can be guaranteed to be completely secure.',
        ),
        _LegalSection(
          title: '10. Data Retention',
          body:
              'We retain information for as long as reasonably necessary to provide services, maintain transaction records, resolve disputes, prevent abuse, meet legal or regulatory obligations, and protect legitimate operational interests. Retention periods may vary depending on the type of information.',
        ),
        _LegalSection(
          title: '11. Your Privacy Rights',
          body:
              'Subject to applicable laws, you may have rights to request access to, correction of, or deletion of certain personal information, or to raise concerns about how information is processed. Some records may need to be retained where required by law or for legitimate operational purposes.',
        ),
        _LegalSection(
          title: '12. Children',
          body:
              'HYELL Wallet is not intended for individuals who are not legally permitted to use the service. If information belonging to an ineligible child is identified, contact us so that we can assess and take appropriate action.',
        ),
        _LegalSection(
          title: '13. Changes to This Policy',
          body:
              'We may update this Privacy Policy as our services or legal requirements change. Updated versions will be made available through the application or other appropriate channels.',
        ),
        _LegalSection(
          title: '14. Contact and Privacy Complaints',
          body:
              'For privacy questions, requests, or complaints, contact HYELL Support at hyellsupport@gmail.com or +234 9010015380.',
        ),
      ],
    );
  }
}

class _LegalDocument extends StatelessWidget {
  final String intro;
  final List<_LegalSection> sections;

  const _LegalDocument({required this.intro, required this.sections});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 35),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.25)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                color: AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  intro,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ...sections.map(
          (section) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? Colors.white.withOpacity(0.08)
                    : const Color(0xFFE5EAE6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  section.body,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'HYELL Wallet',
            style: TextStyle(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _LegalSection {
  final String title;
  final String body;

  const _LegalSection({required this.title, required this.body});
}
