import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../services/marketing_campaign_service.dart';
import '../../../widgets/campaign_navigation.dart';

// ======================================================
// DATA CAMPAIGN
// ======================================================

class DataScreenCampaignBanner extends StatelessWidget {
  const DataScreenCampaignBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return const _CampaignLoader(
      placement: 'data',
      subtitle: 'Discover exciting deals and save on data!',
    );
  }
}

// ======================================================
// AIRTIME CAMPAIGN
// ======================================================

class AirtimeScreenCampaignBanner extends StatelessWidget {
  const AirtimeScreenCampaignBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return const _CampaignLoader(
      placement: 'airtime',
      subtitle: 'Discover exciting airtime deals!',
      fallbackAspectRatio: 2.8,
    );
  }
}

// ======================================================
// SHARED CAMPAIGN LOADER
// ======================================================
class _CampaignLoader extends StatefulWidget {
  final String placement;
  final String subtitle;
  final double fallbackAspectRatio;

  const _CampaignLoader({
    required this.placement,
    required this.subtitle,
    this.fallbackAspectRatio = 2.8,
  });

  @override
  State<_CampaignLoader> createState() => _CampaignLoaderState();
}

class _CampaignLoaderState extends State<_CampaignLoader> {
  MarketingCampaign? _campaign;

  @override
  void initState() {
    super.initState();
    _loadCampaign();
  }

  Future<void> _loadCampaign() async {
    try {
      final campaign = await MarketingCampaignService.getActiveCampaign(
        widget.placement,
      );

      if (!mounted) return;

      setState(() {
        _campaign = campaign;
      });
    } catch (e) {
      debugPrint('HYELL ${widget.placement.toUpperCase()} ERROR: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_campaign == null) {
      return _CampaignFallback(
        subtitle: widget.subtitle,
        aspectRatio: widget.fallbackAspectRatio,
        responsive: widget.placement == 'airtime',
      );
    }

    return MarketingCampaignBanner(
      key: ValueKey('${_campaign!.id}_${_campaign!.mediaUrl}'),
      campaign: _campaign!,
    );
  }
}

// ======================================================
// ANIMATED HYELL OFFERS
// ======================================================

class _CampaignFallback extends StatefulWidget {
  final String subtitle;
  final double aspectRatio;
  final bool responsive;

  const _CampaignFallback({
    super.key,
    required this.subtitle,
    this.aspectRatio = 2.8,
    this.responsive = false,
  });

  @override
  State<_CampaignFallback> createState() => _CampaignFallbackState();
}

class _CampaignFallbackState extends State<_CampaignFallback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    final curvedAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.92,
      end: 1.08,
    ).animate(curvedAnimation);

    _fadeAnimation = Tween<double>(
      begin: 0.65,
      end: 1,
    ).animate(curvedAnimation);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;

        final compact = widget.responsive && width < 360;

        final calculatedHeight = width / widget.aspectRatio;

        final bannerHeight =
            widget.responsive && width < 320 && calculatedHeight < 150
            ? 150.0
            : calculatedHeight;

        final horizontalPadding = compact ? 14.0 : 18.0;
        final verticalPadding = compact ? 12.0 : 14.0;
        final iconSize = compact ? 58.0 : 76.0;
        final iconSizeValue = compact ? 32.0 : 42.0;
        final headingSize = compact ? 17.0 : 19.0;

        return SizedBox(
          width: double.infinity,
          height: bannerHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF00C853),
                    Color(0xFF008C45),
                    Color(0xFF006B35),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'HYELL OFFERS',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'More Value.\nLess Spending.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: headingSize,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: compact ? 6 : 8),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Container(
                        width: iconSize,
                        height: iconSize,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.local_offer_rounded,
                          color: Colors.white,
                          size: iconSizeValue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ======================================================
// MARKETING CAMPAIGN BANNER
// ======================================================

class MarketingCampaignBanner extends StatefulWidget {
  final MarketingCampaign campaign;

  const MarketingCampaignBanner({super.key, required this.campaign});

  @override
  State<MarketingCampaignBanner> createState() =>
      _MarketingCampaignBannerState();
}

class _MarketingCampaignBannerState extends State<MarketingCampaignBanner>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;

  bool _ready = false;
  bool _initializing = false;

  int _generation = 0;

  bool get _isVideo => widget.campaign.mediaType.toLowerCase() == 'video';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    if (_isVideo) {
      _initializeVideo();
    }
  }

  // ======================================================
  // INITIALIZE VIDEO - NO AUTOMATIC RETRIES
  // ======================================================

  Future<void> _initializeVideo() async {
    if (!mounted || _initializing) return;

    _initializing = true;
    final generation = ++_generation;

    VideoPlayerController? controller;

    try {
      controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.campaign.mediaUrl),
      );

      _controller = controller;
      controller.addListener(_onVideoChanged);

      await controller.initialize();

      if (!mounted || generation != _generation || _controller != controller) {
        await controller.dispose();
        return;
      }

      await controller.setVolume(0);
      await controller.setLooping(true);
      await controller.play();

      if (!mounted || generation != _generation) return;

      setState(() {
        _ready = true;
      });

      debugPrint('HYELL: Campaign video playing.');
    } catch (e) {
      debugPrint('HYELL VIDEO ERROR: $e');

      if (_controller == controller) {
        _controller = null;
      }

      controller?.removeListener(_onVideoChanged);

      if (controller != null) {
        await controller.dispose();
      }

      if (mounted && generation == _generation) {
        setState(() {
          _ready = false;
        });
      }
    } finally {
      if (generation == _generation) {
        _initializing = false;
      }
    }
  }

  // ======================================================
  // VIDEO LISTENER
  // ======================================================

  void _onVideoChanged() {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (controller.value.hasError && _ready && mounted) {
      debugPrint('HYELL PLAYER ERROR: ${controller.value.errorDescription}');

      setState(() {
        _ready = false;
      });
    }
  }

  // ======================================================
  // DESTINATION NAVIGATION
  // ======================================================

  void _openDestination() {
    final destination = widget.campaign.destination.trim();

    if (destination.isEmpty) return;

    CampaignNavigation.of(context)?.navigate(destination);
  }

  // ======================================================
  // BANNER UI
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _openDestination,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 2.8,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: _isVideo ? _buildVideo() : _buildImage(),
          ),
        ),
      ),
    );
  }

  // ======================================================
  // VIDEO DISPLAY
  // ======================================================

  Widget _buildVideo() {
    final controller = _controller;

    if (!_ready || controller == null || !controller.value.isInitialized) {
      return _CampaignFallback(
        key: const ValueKey('campaign-fallback'),
        subtitle: 'Discover exciting HYELL offers!',
      );
    }

    final size = controller.value.size;

    if (size.width <= 0 || size.height <= 0) {
      return _CampaignFallback(subtitle: 'Discover exciting HYELL offers!');
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: VideoPlayer(controller),
        ),
      ),
    );
  }

  // ======================================================
  // IMAGE DISPLAY
  // ======================================================

  Widget _buildImage() {
    return Image.network(
      widget.campaign.mediaUrl,
      key: ValueKey(widget.campaign.mediaUrl),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) {
        return _CampaignFallback(subtitle: 'Discover exciting HYELL offers!');
      },
    );
  }

  // ======================================================
  // APP LIFECYCLE
  // ======================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized || !_ready) {
      return;
    }

    if (state == AppLifecycleState.resumed && !controller.value.isPlaying) {
      controller.play().catchError((Object error) {
        debugPrint('HYELL VIDEO RESUME ERROR: $error');
      });
    }
  }

  // ======================================================
  // DISPOSE
  // ======================================================

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _generation++;

    _controller?.removeListener(_onVideoChanged);
    _controller?.dispose();

    super.dispose();
  }
}
