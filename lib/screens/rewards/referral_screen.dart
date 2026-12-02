import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/rendering.dart';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/widgets/hyell_loader.dart';
import 'package:hyell_wallet/services/referral_service.dart';
import 'package:hyell_wallet/services/auth_service.dart';

class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  ReferralCampaign? _campaign;
  bool _isLoading = true;
  String? _error;
  bool _isSharing = false;

  final GlobalKey _posterKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadCampaign();
  }

  Future<void> _loadCampaign() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final campaign = await ReferralService.getActiveCampaign();

      if (!mounted) return;

      setState(() {
        _campaign = campaign;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _shareCampaign() async {
    final campaign = _campaign;
    if (campaign == null || _isSharing) return;

    setState(() => _isSharing = true);
    String stage = 'starting';
    bool dialogOpen = false;

    try {
      stage = 'fetching referral account';
      final user = await AuthService.getMe();
      final rawCode = (user['referral_code'] ?? user['username'] ?? '')
          .toString()
          .trim();
      if (rawCode.isEmpty) {
        throw Exception(
          'Your referral username was not returned by the server.',
        );
      }

      final username = rawCode
          .replaceFirst(RegExp(r'^HYELL-', caseSensitive: false), '')
          .toUpperCase();
      if (!RegExp(r'^[A-Z0-9_]{3,30}$').hasMatch(username)) {
        throw Exception('Invalid referral username: $rawCode');
      }

      // Temporary website URL. Replace with the real HYELL website before launch.
      final referralLink = Uri.https('hyell.com', '/wallet', {
        'ref': username,
      }).toString();

      stage = 'downloading campaign artwork';
      Uint8List? campaignImage;
      if (campaign.imageUrl.trim().isNotEmpty) {
        final imageUri = Uri.tryParse(campaign.imageUrl.trim());
        if (imageUri == null ||
            (imageUri.scheme != 'https' && imageUri.scheme != 'http')) {
          throw Exception('The campaign artwork URL is invalid.');
        }
        final response = await http
            .get(imageUri)
            .timeout(const Duration(seconds: 30));
        if (response.statusCode != 200) {
          throw Exception(
            'Artwork download returned HTTP ${response.statusCode}.',
          );
        }
        campaignImage = response.bodyBytes;
      }

      if (!mounted) return;
      final headline = campaign.headline.isNotEmpty
          ? campaign.headline
          : campaign.name;

      stage = 'rendering poster';
      final dialogFuture = showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          insetPadding: const EdgeInsets.all(8),
          child: RepaintBoundary(
            key: _posterKey,
            child: _ReferralPoster(
              campaignName: campaign.name,
              headline: headline,
              description: campaign.description,
              campaignImage: campaignImage,
              username: username,
              referralLink: referralLink,
            ),
          ),
        ),
      );
      dialogOpen = true;

      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 150));

      stage = 'capturing poster';
      final renderObject = _posterKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw Exception('Poster render boundary was not ready.');
      }
      if (!renderObject.hasSize) {
        throw Exception('Poster has no render size yet.');
      }

      final image = await renderObject.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw Exception('PNG conversion failed.');
      final pngBytes = data.buffer.asUint8List();

      stage = 'closing poster preview';
      if (mounted && dialogOpen) {
        Navigator.of(context, rootNavigator: true).pop();
        dialogOpen = false;
      }
      await dialogFuture;

      stage = 'saving poster file';
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/hyell_referral_${username.toLowerCase()}.png',
      );
      await file.writeAsBytes(pngBytes, flush: true);
      if (!await file.exists() || await file.length() == 0) {
        throw Exception('The generated PNG file is empty.');
      }

      final message =
          'Join me on HYELL!\n\n$headline\n\n'
          '${campaign.description}\n\n'
          'My referral username: HYELL-$username\n\n'
          'Join HYELL Wallet: $referralLink';

      stage = 'opening Android share sheet';
      final result = await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: 'Join me on HYELL!',
          files: [XFile(file.path, mimeType: 'image/png')],
        ),
      );

      debugPrint('HYELL share result: $result');
    } catch (e, stackTrace) {
      debugPrint('HYELL SHARE FAILED at $stage: $e');
      debugPrint('$stackTrace');
      if (mounted) _showMessage('Share failed at $stage: $e');
    } finally {
      if (mounted && dialogOpen) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Refer & Earn',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        centerTitle: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadCampaign,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // INTRODUCTION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primaryDark.withValues(alpha: 0.22)
                      : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.people_alt_rounded,
                        color: AppColors.primary,
                        size: 27,
                      ),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      'Good things are better shared.',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Invite your friends to experience HYELL. '
                      'Discover campaigns and rewards created for our community.',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 27),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Featured Campaign',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.campaign_rounded,
                    color: AppColors.primary,
                    size: 23,
                  ),
                ],
              ),

              const SizedBox(height: 13),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 55),
                  child: Center(
                    child: HyellLoader(
                      size: 65,
                      showLabel: true,
                      label: 'Loading campaign...',
                      color: AppColors.primary,
                    ),
                  ),
                )
              else if (_error != null)
                _CampaignMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Could not load campaign',
                  message: _error!,
                  buttonText: 'Try Again',
                  onPressed: _loadCampaign,
                )
              else if (_campaign == null)
                const _CampaignMessage(
                  icon: Icons.card_giftcard_rounded,
                  title: 'No active campaign',
                  message:
                      'There are no featured referral campaigns right now. '
                      'Please check back soon.',
                )
              else
                _buildCampaignCard(_campaign!, colors),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isSharing ? null : _shareCampaign,
                  icon: _isSharing
                      ? const SizedBox(
                          height: 17,
                          width: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      : const Icon(Icons.share_rounded),
                  label: Text(
                    _isSharing ? 'Preparing your poster...' : 'Share Campaign',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 27),

              Text(
                'How it works',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 14),

              const _StepCard(
                number: '01',
                icon: Icons.person_add_alt_1_rounded,
                title: 'Invite your friends',
                description:
                    'Share HYELL with people who would enjoy using it.',
              ),

              const SizedBox(height: 10),

              const _StepCard(
                number: '02',
                icon: Icons.phone_android_rounded,
                title: 'They join HYELL',
                description:
                    'Your friends sign up and start exploring the wallet.',
              ),

              const SizedBox(height: 10),

              const _StepCard(
                number: '03',
                icon: Icons.card_giftcard_rounded,
                title: 'Earn eligible rewards',
                description:
                    'Qualifying activities may unlock rewards according '
                    'to the active campaign terms.',
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? colors.surface
                      : AppColors.primarySoft.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Rewards depend on campaign eligibility and '
                        'the applicable terms. Always check the campaign '
                        'details before participating.',
                        style: TextStyle(
                          color: isDark
                              ? colors.onSurfaceVariant
                              : AppColors.primaryDark,
                          fontSize: 11.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCampaignCard(ReferralCampaign campaign, ColorScheme colors) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (campaign.imageUrl.isNotEmpty)
            AspectRatio(
              aspectRatio: 2.15,
              child: Image.network(
                campaign.imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) {
                    debugPrint('HYELL IMAGE LOADED: ${campaign.imageUrl}');
                    return child;
                  }

                  return Container(
                    color: AppColors.primarySoft,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('HYELL IMAGE ERROR: $error');
                  debugPrint('HYELL IMAGE URL: ${campaign.imageUrl}');
                  debugPrint('HYELL IMAGE STACK: $stackTrace');

                  return Container(
                    color: AppColors.primarySoft,
                    alignment: Alignment.center,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.broken_image_rounded,
                          color: AppColors.primaryDark,
                          size: 42,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Campaign image unavailable',
                          style: TextStyle(color: AppColors.primaryDark),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'HYELL FEATURED',
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),

                const SizedBox(height: 13),

                Text(
                  campaign.headline.isNotEmpty
                      ? campaign.headline
                      : campaign.name,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.25,
                  ),
                ),

                if (campaign.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    campaign.description,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                      height: 1.55,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Decorative campaign CTA.
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        campaign.ctaText.isNotEmpty
                            ? campaign.ctaText
                            : 'Explore Campaign',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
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

class _StepCard extends StatelessWidget {
  final String number;
  final IconData icon;
  final String title;
  final String description;

  const _StepCard({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.07)),
      ),
      child: Row(
        children: [
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.primaryDark, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Text(
            number,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _CampaignMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? buttonText;
  final VoidCallback? onPressed;

  const _CampaignMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.buttonText,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 37),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 11.5,
              height: 1.5,
            ),
          ),
          if (buttonText != null && onPressed != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onPressed,
              child: Text(
                buttonText!,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReferralPoster extends StatelessWidget {
  final String campaignName;
  final String headline;
  final String description;
  final Uint8List? campaignImage;
  final String username;
  final String referralLink;

  const _ReferralPoster({
    required this.campaignName,
    required this.headline,
    required this.description,
    required this.campaignImage,
    required this.username,
    required this.referralLink,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 360,
      height: 520,
      child: Container(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // HYELL header.
            Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              color: AppColors.primary,
              child: Row(
                children: [
                  Container(
                    height: 34,
                    width: 34,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(
                        'assets/images/hyell_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'HYELL',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 21,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'JOIN THE COMMUNITY',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 9,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),

            // Campaign artwork.
            SizedBox(
              height: 190,
              child: campaignImage != null
                  ? Image.memory(
                      campaignImage!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    )
                  : Container(
                      color: AppColors.primarySoft,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.campaign_rounded,
                        size: 65,
                        color: AppColors.primary,
                      ),
                    ),
            ),

            // Campaign information.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      campaignName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF17221B),
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF59645D),
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                    const Spacer(),

                    // Referral username and QR.
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'YOUR REFERRAL USERNAME',
                                style: TextStyle(
                                  color: Color(0xFF758078),
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'HYELL-$username',
                                style: const TextStyle(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: const Text(
                                  'JOIN HYELL',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: QrImageView(
                            data: referralLink,
                            version: QrVersions.auto,
                            size: 92,
                            backgroundColor: Colors.white,
                            errorCorrectionLevel: QrErrorCorrectLevel.H,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Poster footer.
            Container(
              height: 31,
              color: AppColors.primaryDark,
              alignment: Alignment.center,
              child: const Text(
                'HYELL WALLET  •  YOUR EVERYDAY WALLET',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
