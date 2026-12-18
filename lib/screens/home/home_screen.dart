import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/profile_picture_service.dart';
import '../../services/wallet_service.dart';
import '../../services/notification_service.dart' as notification_api;
import '../../widgets/hyell_loader.dart';
import '../wallet/add_money_screen.dart';
import '../profile/profile_screen.dart';
import '../notifications/notification_screen.dart';
import 'widgets/balance_card.dart';
import 'widgets/recent_transactions.dart';
import 'widgets/quick_services.dart';
import 'widgets/offers_section.dart';
import 'widgets/rewards_preview.dart';
import '../../models/dynamic_ui_config.dart';
import '../../services/dynamic_ui_service.dart';
import '../../widgets/dynamic_ui_renderer.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenMore;

  const HomeScreen({super.key, required this.onOpenMore});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // Wallet balance.
  double? _balance;
  bool _isLoadingBalance = true;
  bool _isFetchingBalance = false;
  String? _balanceError;
  bool _isBalanceVisible = true;

  // Profile information.
  String _username = 'Hyell';
  Uint8List? _profilePicture;
  bool _isLoadingProfile = true;

  // Notifications and transactions.
  int _transactionsRefreshKey = 0;
  int _unreadCount = 0;

  // Page refresh state.
  bool _isInitialLoading = true;
  bool _isRefreshingPage = false;

  // Automatic balance refresh.

  bool _appIsResumed = true;
  Timer? _balanceRefreshTimer;

  // dynmic ui

  DynamicUIConfig? _dynamicUIConfig;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _loadInitialData();
    _startBalanceRefreshTimer();

    // Load remote UI without blocking wallet loading.
    _loadDynamicUI();
  }

  // ---------------------------------------------------------
  // INITIAL PAGE LOAD
  // ---------------------------------------------------------

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadBalance(),
      _loadHeaderProfile(),
      _loadUnreadCount(),
    ]);

    if (!mounted) return;

    setState(() {
      _isInitialLoading = false;
    });
  }

  // ---------------------------------------------------------
  // AUTOMATIC BALANCE REFRESH EVERY 6 SECONDS
  // ---------------------------------------------------------

  void _startBalanceRefreshTimer() {
    _balanceRefreshTimer?.cancel();

    _balanceRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted || !_appIsResumed || _isFetchingBalance) {
        return;
      }

      _loadBalance();
    });
  }

  void _stopBalanceRefreshTimer() {
    _balanceRefreshTimer?.cancel();
    _balanceRefreshTimer = null;
  }

  // ---------------------------------------------------------
  // APP LIFECYCLE
  // ---------------------------------------------------------

  Future<void> _loadDynamicUI() async {
    final config = await DynamicUIService.loadConfig();

    if (!mounted || config == null) return;

    setState(() {
      _dynamicUIConfig = config;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _appIsResumed = true;

      // Immediately refresh wallet balance.
      _loadBalance();

      _startBalanceRefreshTimer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _appIsResumed = false;

      _stopBalanceRefreshTimer();
    }
  }

  // ---------------------------------------------------------
  // BALANCE
  // ---------------------------------------------------------

  Future<void> _loadBalance() async {
    if (!mounted || _isFetchingBalance) return;

    _isFetchingBalance = true;

    try {
      final balance = await WalletService.getBalance();

      if (!mounted) return;

      setState(() {
        _balance = balance;
        _balanceError = null;
        _isLoadingBalance = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        if (_balance == null) {
          _balanceError = e.toString().replaceFirst('Exception: ', '');
        }

        // Keep the last successfully loaded balance visible
        // if a later refresh encounters a network error.
        _isLoadingBalance = false;
      });
    } finally {
      _isFetchingBalance = false;
    }
  }

  // ---------------------------------------------------------
  // PROFILE
  // ---------------------------------------------------------

  Future<void> _loadHeaderProfile() async {
    if (!mounted) return;

    setState(() {
      _isLoadingProfile = true;
    });

    try {
      final results = await Future.wait([
        AuthService.getMe(),
        ProfilePictureService.getPicture(),
      ]);

      final user = results[0] as Map<String, dynamic>;
      final picture = results[1] as Uint8List?;

      final name =
          user['username'] ?? user['display_name'] ?? user['name'] ?? 'Hyell';

      if (!mounted) return;

      setState(() {
        _username = name.toString().trim().isNotEmpty
            ? name.toString()
            : 'Hyell';

        _profilePicture = picture;
        _isLoadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoadingProfile = false;
      });
    }
  }

  // ---------------------------------------------------------
  // NOTIFICATIONS
  // ---------------------------------------------------------

  Future<void> _loadUnreadCount() async {
    try {
      final count = await notification_api.NotificationService.getUnreadCount();

      if (!mounted) return;

      setState(() {
        _unreadCount = count;
      });
    } catch (_) {
      // Keep Home usable if notifications cannot be loaded.
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));

    if (!mounted) return;

    await _loadUnreadCount();
  }

  // ---------------------------------------------------------
  // COMPLETE HOME PAGE REFRESH
  // ---------------------------------------------------------

  Future<void> _refreshPage({bool showLoader = true}) async {
    if (!mounted || _isRefreshingPage) return;

    setState(() {
      _isRefreshingPage = showLoader;
      _transactionsRefreshKey++;
    });

    try {
      await Future.wait([
        _loadBalance(),
        _loadHeaderProfile(),
        _loadUnreadCount(),
      ]);
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshingPage = false;
        });
      }
    }
  }

  // ---------------------------------------------------------
  // NAVIGATION
  // ---------------------------------------------------------

  Future<void> _openProfile() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));

    if (!mounted) return;

    await _loadHeaderProfile();
  }

  Future<void> _openAddMoney() async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const AddMoneyScreen()));

    if (!mounted || result != true) return;

    await _refreshPage(showLoader: true);
  }

  // ---------------------------------------------------------
  // AVATAR
  // ---------------------------------------------------------

  Widget _buildAvatar({double radius = 22}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      backgroundImage: _profilePicture != null
          ? MemoryImage(_profilePicture!)
          : null,
      child: _profilePicture == null
          ? Icon(Icons.person_outline, size: radius * 1.1, color: Colors.black)
          : null,
    );
  }

  // ---------------------------------------------------------
  // NOTIFICATION BUTTON
  // ---------------------------------------------------------

  Widget _buildNotificationButton(bool isDark) {
    return IconButton(
      onPressed: _openNotifications,
      tooltip: 'Notifications',
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 28,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),

          if (_unreadCount > 0)
            Positioned(
              right: -5,
              top: -5,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF0D0F0E)
                        : const Color(0xFFF8FAF9),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    _unreadCount > 99 ? '99+' : _unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // BALANCE SECTION
  // ---------------------------------------------------------

  Widget _buildBalanceSection() {
    if (_isLoadingBalance && _balance == null) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: HyellLoader(
            size: 64,
            showLabel: true,
            label: 'Loading wallet...',
          ),
        ),
      );
    }

    if (_balanceError != null && _balance == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(_balanceError!, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _loadBalance,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return BalanceCard(
      balance: _balance ?? 0,
      isBalanceVisible: _isBalanceVisible,
      onVisibilityChanged: () {
        setState(() {
          _isBalanceVisible = !_isBalanceVisible;
        });
      },
      onAddMoneyPressed: _openAddMoney,
    );
  }

  // ---------------------------------------------------------
  // FULL PAGE REFRESH LOADER
  // ---------------------------------------------------------

  Widget _buildRefreshOverlay(bool isDark) {
    if (!_isInitialLoading && !_isRefreshingPage) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: ColoredBox(
        color: isDark
            ? const Color(0xFF0D0F0E).withValues(alpha: 0.94)
            : const Color(0xFFF8FAF9).withValues(alpha: 0.94),
        child: const Center(
          child: HyellLoader(
            size: 76,
            showLabel: true,
            label: 'Refreshing HYELL...',
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // HOME PAGE
  // ---------------------------------------------------------

  Widget _buildDynamicHomeSection(HomeSection section) {
    switch (section.type) {
      case 'balance_card':
        return _buildBalanceSection();

      case 'recent_transactions':
        if (!_isBalanceVisible) {
          return const SizedBox.shrink();
        }

        return Transform.translate(
          offset: const Offset(0, -8),
          child: RecentTransaction(key: ValueKey(_transactionsRefreshKey)),
        );

      case 'quick_services':
        return Transform.translate(
          offset: const Offset(1, -1),
          child: QuickServices(onOpenMore: widget.onOpenMore),
        );

      case 'offers':
        return Transform.translate(
          offset: const Offset(0, 10),
          child: const OffersSection(),
        );

      case 'rewards_preview':
        return Transform.translate(
          offset: const Offset(0, 20),
          child: const RewardsPreview(),
        );

      case 'campaign_banner':
        final imageUrl = section.imageUrl;

        if (imageUrl == null || imageUrl.isEmpty) {
          return const SizedBox.shrink();
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(
            imageUrl,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        );

      default:
        // Unknown section types must never break Home.
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    final sectionSpacing = screenHeight < 300 ? 4.0 : 8.0;

    final screenWidth = MediaQuery.of(context).size.width;

    final sectionWidthSpacing = screenWidth < 400 ? 4.0 : 8.0;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final hour = DateTime.now().hour;

    final greeting = hour >= 5 && hour < 12
        ? 'Good morning ☀️'
        : hour >= 12 && hour < 17
        ? 'Good afternoon 🌤️'
        : 'Good evening 🌙';

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D0F0E)
          : const Color(0xFFF8FAF9),

      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // FIXED HOME HEADER
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: _openProfile,
                        borderRadius: BorderRadius.circular(50),
                        child: _isLoadingProfile
                            ? CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.primary.withValues(
                                  alpha: 0.3,
                                ),
                                child: const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : _buildAvatar(),
                      ),

                      SizedBox(width: sectionWidthSpacing),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                              ),
                            ),

                            const SizedBox(height: 2),

                            Text(
                              _username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      _buildNotificationButton(isDark),
                    ],
                  ),
                ),

                SizedBox(height: sectionSpacing),

                // SCROLLABLE HOME CONTENT
                Expanded(
                  child: RefreshIndicator(
                    triggerMode: RefreshIndicatorTriggerMode.onEdge,
                    color: Colors.transparent,
                    backgroundColor: Colors.transparent,
                    strokeWidth: 0,
                    onRefresh: () => _refreshPage(showLoader: true),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: ClampingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          DynamicUIRenderer(
                            sections:
                                _dynamicUIConfig?.home.sections ?? const [],
                            sectionBuilder: _buildDynamicHomeSection,
                            fallback: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildBalanceSection(),

                                if (_isBalanceVisible)
                                  Transform.translate(
                                    offset: const Offset(0, -8),
                                    child: RecentTransaction(
                                      key: ValueKey(_transactionsRefreshKey),
                                    ),
                                  ),

                                Transform.translate(
                                  offset: const Offset(1, -1),
                                  child: QuickServices(
                                    onOpenMore: widget.onOpenMore,
                                  ),
                                ),

                                Transform.translate(
                                  offset: const Offset(0, 10),
                                  child: const OffersSection(),
                                ),

                                Transform.translate(
                                  offset: const Offset(0, 20),
                                  child: const RewardsPreview(),
                                ),
                              ],
                            ),
                          ),

                          // Bottom space above navigation.
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // HYELL FULL-PAGE LOADING OVERLAY
            _buildRefreshOverlay(isDark),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------

  @override
  void dispose() {
    _stopBalanceRefreshTimer();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }
}
