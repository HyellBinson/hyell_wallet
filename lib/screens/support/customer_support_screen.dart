import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';

class CustomerSupportScreen extends StatelessWidget {
  const CustomerSupportScreen({super.key});

  static const String _supportPhone = '+2349010015380';
  static const String _whatsappNumber = '2349010015380';
  static const String _supportEmail = 'hyellsupport@gmail.com';

  Color _mainText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? Colors.white
      : const Color(0xFF17221D);

  Color _secondaryText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFD0D8D3)
      : const Color(0xFF526159);

  Color _cardColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF202A25)
      : Colors.white;

  Color _borderColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? Colors.white.withOpacity(0.13)
      : const Color(0xFFE3EAE5);

  Future<void> _openWhatsApp(BuildContext context) async {
    const message =
        'Hello HYELL Support 👋\n\n'
        'I need assistance with my HYELL Wallet account.\n\n'
        'Please how can you help me?';

    final uri = Uri.parse(
      'https://wa.me/$_whatsappNumber?text=${Uri.encodeComponent(message)}',
    );

    await _launch(context, uri, 'WhatsApp');
  }

  Future<void> _sendEmail(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: {
        'subject': 'HYELL Wallet Support Request',
        'body':
            'Hello HYELL Support,\n\n'
            'I need assistance with my HYELL Wallet account.\n\n'
            'My issue:\n\n'
            'Thank you.',
      },
    );

    await _launch(context, uri, 'Email');
  }

  Future<void> _makeCall(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: _supportPhone);

    await _launch(context, uri, 'Phone');
  }

  Future<void> _launch(BuildContext context, Uri uri, String service) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        _showMessage(context, 'Could not open $service.');
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Unable to open $service. Please try again.');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final faqs = [
      {
        'question': 'What should I do if my deposit is not reflected?',
        'answer':
            'First, check your transaction history. If your wallet has not been credited after a successful payment, contact HYELL Support with your transaction reference and payment evidence.',
      },
      {
        'question': 'What happens if my data purchase fails?',
        'answer':
            'Check your transaction history for the purchase status. If you were debited but did not receive your data, contact support with your transaction reference.',
      },
      {
        'question': 'How can I change my login PIN?',
        'answer':
            'Open Me, go to Security Center and select Change Login PIN. Follow the verification instructions.',
      },
      {
        'question': 'How can I change my transaction PIN?',
        'answer':
            'Open Me, go to Security Center and select Change Transaction PIN. Complete the required verification.',
      },
      {
        'question': 'How do I get my referral rewards?',
        'answer':
            'Open the Rewards section in your HYELL Wallet to view your referral deals and available rewards. Make sure the referred user meets the qualifying conditions.',
      },
      {
        'question': 'How can I contact HYELL Support?',
        'answer':
            'You can contact us through WhatsApp, email or phone using the contact options on this screen.',
      },
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: AppBar(
        title: Text(
          'Customer Support',
          style: TextStyle(
            color: _mainText(context),
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: _mainText(context)),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 35),
          children: [
            _buildHeader(context),

            const SizedBox(height: 28),

            _sectionHeading(
              context,
              'Get in touch',
              'Choose how you would like to contact our support team.',
            ),

            const SizedBox(height: 16),

            _buildWhatsAppCard(context),

            const SizedBox(height: 13),

            _buildContactCard(
              context: context,
              icon: Icons.email_outlined,
              title: 'Email Support',
              subtitle: _supportEmail,
              description: 'Send us an email about your issue.',
              buttonText: 'Send Email',
              onTap: () => _sendEmail(context),
            ),

            const SizedBox(height: 13),

            _buildContactCard(
              context: context,
              icon: Icons.phone_outlined,
              title: 'Phone Support',
              subtitle: '+234 901 001 5380',
              description: 'Call our support number directly.',
              buttonText: 'Call Now',
              onTap: () => _makeCall(context),
            ),

            const SizedBox(height: 30),

            _sectionHeading(
              context,
              'Frequently Asked Questions',
              'Tap a question to read the answer and find help quickly.',
            ),

            const SizedBox(height: 16),

            ...faqs.map(
              (faq) => _buildFaq(context, faq['question']!, faq['answer']!),
            ),

            const SizedBox(height: 25),

            Center(
              child: Column(
                children: [
                  Text(
                    'HYELL Wallet',
                    style: TextStyle(
                      color: _mainText(context),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'We are here to help you.',
                    style: TextStyle(
                      color: _secondaryText(context),
                      fontSize: 13,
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

  Widget _sectionHeading(BuildContext context, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _mainText(context),
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(
            color: _secondaryText(context),
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.22),
            AppColors.primary.withOpacity(0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.headset_mic_rounded,
              color: Colors.white,
              size: 29,
            ),
          ),

          const SizedBox(height: 17),

          Text(
            'How can we help you?',
            style: TextStyle(
              color: _mainText(context),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 9),

          Text(
            'Need help with your wallet, payments, data purchases or account? Choose one of the support options below and our team will be happy to assist you.',
            style: TextStyle(
              color: _mainText(context),
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsAppCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.green.withOpacity(0.45), width: 1.2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 49,
                width: 49,
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.chat_rounded,
                  color: Colors.green,
                  size: 27,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WhatsApp Support',
                      style: TextStyle(
                        color: _mainText(context),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '+234 901 001 5380',
                      style: TextStyle(
                        color: _secondaryText(context),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Recommended',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Chat with HYELL Support directly on WhatsApp.',
              style: TextStyle(
                color: _secondaryText(context),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),

          const SizedBox(height: 17),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openWhatsApp(context),
              icon: const Icon(Icons.chat_rounded),
              label: const Text(
                'Chat on WhatsApp',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required String description,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.13),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: _mainText(context),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,
                  style: TextStyle(
                    color: _mainText(context),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  description,
                  style: TextStyle(
                    color: _secondaryText(context),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 5),

          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            ),
            child: Text(
              buttonText,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaq(BuildContext context, String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: _cardColor(context),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 17),
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text(
            question,
            style: TextStyle(
              color: _mainText(context),
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                answer,
                style: TextStyle(
                  color: _mainText(context),
                  fontSize: 13,
                  height: 1.7,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
