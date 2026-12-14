import 'dart:math' as math;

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

class _OffersSectionState extends State<OffersSection>
    with TickerProviderStateMixin {
  late Future<MarketingCampaign?> _campaignFuture;

  late final AnimationController _entranceController;
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();

    _loadCampaign();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  void _loadCampaign() {
    _campaignFuture = MarketingCampaignService.getActiveCampaign('homescreen');
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _openRewards() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RewardsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 23,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Offers for you',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _ambientController,
              builder: (context, child) {
                return Transform.rotate(
                  angle: math.sin(_ambientController.value * math.pi) * 0.12,
                  child: child,
                );
              },
              child: Icon(
                Icons.auto_awesome_rounded,
                color: theme.colorScheme.primary,
                size: 19,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        FadeTransition(
          opacity: CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOut,
          ),
          child: SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0, 0.12),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: _entranceController,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: FutureBuilder<MarketingCampaign?>(
              future: _campaignFuture,
              builder: (context, snapshot) {
                final campaign = snapshot.data;

                if (campaign != null && campaign.mediaUrl.isNotEmpty) {
                  return MarketingCampaignBanner(campaign: campaign);
                }

                return _buildAnimatedOffer(context);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedOffer(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _ambientController,
      builder: (context, child) {
        final animation = _ambientController.value;

        return Container(
          width: double.infinity,
          height: 130,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF064D30), Color(0xFF087B42), Color(0xFF00A951)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xFF00C853,
                ).withValues(alpha: isDark ? 0.13 : 0.20),
                blurRadius: 18 + animation * 7,
                spreadRadius: 1,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Background decorative circles.
              Positioned(
                right: -35,
                top: -65,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.055),
                  ),
                ),
              ),

              Positioned(
                right: 55,
                bottom: -85,
                child: Container(
                  width: 125,
                  height: 125,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.045),
                  ),
                ),
              ),

              // Floating sparkles.
              _sparkle(left: 155, top: 17, animation: animation, size: 13),

              _sparkle(right: 90, top: 15, animation: animation, size: 10),

              _sparkle(right: 20, bottom: 23, animation: animation, size: 15),

              // Floating gift illustration.
              Positioned(
                right: 15,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Transform.translate(
                    offset: Offset(0, math.sin(animation * math.pi) * -6),
                    child: Transform.rotate(
                      angle: math.sin(animation * math.pi) * 0.06,
                      child: _buildGiftIcon(),
                    ),
                  ),
                ),
              ),

              // Offer content.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 95, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Get more from HYELL',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Buy data and airtime, earn rewards.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 10.5,
                        height: 1.3,
                      ),
                    ),

                    const SizedBox(height: 9),

                    _buildExploreButton(context),
                  ],
                ),
              ),

              // Moving shine effect.
              Positioned(
                top: -15,
                bottom: -15,
                left: animation * 340 - 45,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: 0.25,
                    child: Container(
                      width: 24,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Colors.white.withValues(alpha: 0.13),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom decorative shine.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: 0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGiftIcon() {
    return Container(
      width: 65,
      height: 65,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.13),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.10),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          Icons.card_giftcard_rounded,
          color: Color(0xFFFFE69A),
          size: 38,
        ),
      ),
    );
  }

  Widget _buildExploreButton(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _openRewards,
        borderRadius: BorderRadius.circular(30),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Explore rewards',
                style: TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(width: 5),
              Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.primaryDark,
                size: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sparkle({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required double animation,
    required double size,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: Transform.translate(
        offset: Offset(0, math.sin(animation * math.pi * 2) * 4),
        child: Transform.scale(
          scale: 0.85 + animation * 0.25,
          child: Icon(
            Icons.auto_awesome_rounded,
            size: size,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ),
    );
  }
}
