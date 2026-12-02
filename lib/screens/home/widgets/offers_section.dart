import 'package:flutter/material.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/screens/rewards/rewards_screen.dart';

import '../../../services/marketing_campaign_service.dart';
import '../widgets/marketing_campaign_banner.dart';

class OffersSection extends StatefulWidget {
  const OffersSection({super.key});

  @override
  State<OffersSection> createState() => _OffersSectionState();
}

class _OffersSectionState extends State<OffersSection> {
  late Future<MarketingCampaign?> _campaignFuture;

  @override
  void initState() {
    super.initState();
    _loadCampaign();
  }

  void _loadCampaign() {
    _campaignFuture = MarketingCampaignService.getActiveCampaign('homescreen');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Offers for you',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),

            const SizedBox(width: 8),
          ],
        ),

        const SizedBox(height: 10),

        FutureBuilder<MarketingCampaign?>(
          future: _campaignFuture,
          builder: (context, snapshot) {
            final campaign = snapshot.data;

            if (campaign != null && campaign.mediaUrl.isNotEmpty) {
              return MarketingCampaignBanner(campaign: campaign);
            }

            // Fallback: preserve the original HYELL rewards offer.
            return _buildDefaultOffer(context, colors);
          },
        ),
      ],
    );
  }

  Widget _buildDefaultOffer(BuildContext context, ColorScheme colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Get more from HYELL',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'Buy data and airtime, earn rewards.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 12),

                FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RewardsScreen()),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.onPrimary,
                    foregroundColor: colors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Explore'),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          const Icon(
            Icons.card_giftcard_rounded,
            color: Colors.white,
            size: 55,
          ),
        ],
      ),
    );
  }
}
