import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/services/auth_service.dart';
import 'package:hyell_wallet/services/profile_picture_service.dart';

import '../auth/login_screen.dart';
import '../settings/settings_screen.dart';
import '../transaction/transactions_screen.dart';
import '../rewards/rewards_screen.dart';
import '../activity/activity_screen.dart';
import '../profile/profile_screen.dart';
import '../../screens/rewards/referral_screen.dart';
import '../security/security_center_screen.dart';
import '../security/security_tips_screen.dart';
import 'package:hyell_wallet/screens/support/customer_support_screen.dart';
import 'package:hyell_wallet/screens/rating/rate_hyell_screen.dart';
import 'package:hyell_wallet/screens/about/about_hyell_screen.dart';

import '../../models/dynamic_ui_config.dart';
import '../../services/dynamic_ui_service.dart';
import '../../widgets/dynamic_component_renderer.dart';

class MeScreen extends StatefulWidget {
  const MeScreen({super.key});

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  String _username = 'Hyell';
  Uint8List? _profilePicture;
  bool _isLoadingProfile = true;
  bool _isLoggingOut = false;
  DynamicUIConfig? _dynamicUIConfig;
  bool _isLoadingDynamicUI = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadDynamicUI();
  }

  // ---------------------------------------------------------
  // PROFILE
  // ---------------------------------------------------------

  Future<void> _loadProfile() async {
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

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );

    if (!mounted) return;

    await _loadProfile();
  }

  // ---------------------------------------------------------
  // LOGOUT
  // ---------------------------------------------------------

  Future<void> _confirmLogout() async {
    if (_isLoggingOut) return;

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;

        return AlertDialog(
          backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Log out?',
            style: TextStyle(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to log out of your HYELL Wallet account?',
            style: TextStyle(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Log out'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;

    await _performLogout();
  }

  Future<void> _performLogout() async {
    if (_isLoggingOut) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      // Existing AuthService logout:
      // unregister push device and clear the access token.
      await AuthService.logout();

      if (!mounted) return;

      // Remove all previous screens and return to login.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoggingOut = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to log out. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _loadDynamicUI() async {
    try {
      final config = await DynamicUIService.loadConfig();

      if (!mounted) return;

      setState(() {
        _dynamicUIConfig = config;
        _isLoadingDynamicUI = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingDynamicUI = false;
      });
    }
  }

  // ---------------------------------------------------------
  // AVATAR
  // ---------------------------------------------------------

  Widget _buildAvatar({double radius = 30}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      backgroundImage: _profilePicture != null
          ? MemoryImage(_profilePicture!)
          : null,
      child: _profilePicture == null
          ? Icon(Icons.person, size: radius * 1.05, color: Colors.black)
          : null,
    );
  }

  // ---------------------------------------------------------
  // STATIC PROFILE HEADER
  // ---------------------------------------------------------

  Widget _buildProfileHeader(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          InkWell(
            onTap: _openProfile,
            borderRadius: BorderRadius.circular(50),
            child: _isLoadingProfile
                ? CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.primary.withOpacity(0.3),
                    child: const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : _buildAvatar(),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, $_username',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'HYELL Wallet',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: Icon(
              Icons.settings_outlined,
              color: isDark ? Colors.white : AppColors.textPrimary,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // SECURITY CARD
  // ---------------------------------------------------------

  Widget _buildSecurityCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primarySoft, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SecurityTipsScreen()),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            const Text('🛡️', style: TextStyle(fontSize: 25)),

            const SizedBox(width: 12),

            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Security Tips',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 4),

                  Text(
                    'Learn how to protect your HYELL account and funds.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.textPrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'View',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // FIRST MENU
  // ---------------------------------------------------------

  Widget _buildFirstMenu(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _menuItem(
            icon: Icons.receipt_long_outlined,
            title: 'Transaction History',
            subtitle: 'View your data and airtime transactions',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TransactionsScreen()),
              );
            },
          ),

          _menuItem(
            icon: Icons.card_giftcard_outlined,
            title: 'My Rewards',
            subtitle: 'View your bonuses and cashback',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RewardsScreen()),
              );
            },
          ),

          _menuItem(
            icon: Icons.bar_chart_outlined,
            title: 'My Activity',
            subtitle: 'See your recent account activity',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ActivityScreen()),
              );
            },
          ),

          _menuItem(
            icon: Icons.people_outline,
            title: 'Invite Friends',
            subtitle: 'Invite friends and earn rewards',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReferralScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // SECOND MENU
  // ---------------------------------------------------------

  Widget _buildSecondMenu(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _menuItem(
            icon: Icons.security_outlined,
            title: 'Security Center',
            subtitle: 'Protect your HYELL account',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SecurityCenterScreen()),
              );
            },
          ),

          _menuItem(
            icon: Icons.support_agent_outlined,
            title: 'Customer Support',
            subtitle: 'Get help with HYELL',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CustomerSupportScreen(),
                ),
              );
            },
          ),

          _menuItem(
            icon: Icons.star_outline,
            title: 'Rate HYELL',
            subtitle: 'Tell us what you think',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RateHyellScreen()),
              );
            },
          ),

          _menuItem(
            icon: Icons.info_outline,
            title: 'About HYELL',
            subtitle: 'Learn more about HYELL',
            isDark: isDark,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutHyellScreen()),
              );
            },
          ),

          _menuItem(
            icon: Icons.logout_rounded,
            title: 'Log out',
            subtitle: 'Sign out of your HYELL account',
            isDark: isDark,
            isDestructive: true,
            onTap: _confirmLogout,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // MENU ITEM
  // ---------------------------------------------------------

  Widget _menuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final titleColor = isDestructive
        ? Colors.red
        : isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;

    return InkWell(
      onTap: _isLoggingOut && isDestructive ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDestructive
                    ? Colors.red.withOpacity(0.10)
                    : isDark
                    ? AppColors.primary.withOpacity(0.15)
                    : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: isDestructive ? Colors.red : AppColors.primary,
                size: 23,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            if (isDestructive && _isLoggingOut)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.red,
                ),
              )
            else
              Icon(
                Icons.chevron_right,
                color: isDestructive
                    ? Colors.red
                    : isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }

  List<DynamicComponentNode> _meChildren(DynamicComponentNode component) {
    return _dynamicUIConfig!.me.components
        .where((item) => item.parentId == component.id && item.visible)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  String _meProperty(
    DynamicComponentNode component,
    String key,
    String fallback,
  ) {
    final value = component.properties[key]?.toString();
    return value == null || value.trim().isEmpty ? fallback : value;
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _openSecurityTips() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SecurityTipsScreen()),
    );
  }

  void _openMeMenuItem(String title) {
    switch (title.toLowerCase().trim()) {
      case 'transaction history':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TransactionsScreen()),
        );
        break;

      case 'my rewards':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RewardsScreen()),
        );
        break;

      case 'my activity':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ActivityScreen()),
        );
        break;

      case 'invite friends':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ReferralScreen()),
        );
        break;

      case 'security center':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SecurityCenterScreen()),
        );
        break;

      case 'customer support':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CustomerSupportScreen()),
        );
        break;

      case 'rate hyell':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RateHyellScreen()),
        );
        break;

      case 'about hyell':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AboutHyellScreen()),
        );
        break;

      case 'log out':
        _confirmLogout();
        break;
    }
  }

  IconData _meMenuIcon(String title) {
    switch (title.toLowerCase().trim()) {
      case 'transaction history':
        return Icons.receipt_long_outlined;
      case 'my rewards':
        return Icons.card_giftcard_outlined;
      case 'my activity':
        return Icons.bar_chart_outlined;
      case 'invite friends':
        return Icons.people_outline;
      case 'security center':
        return Icons.security_outlined;
      case 'customer support':
        return Icons.support_agent_outlined;
      case 'rate hyell':
        return Icons.star_outline;
      case 'about hyell':
        return Icons.info_outline;
      case 'log out':
        return Icons.logout_rounded;
      default:
        return Icons.settings_outlined;
    }
  }

  Widget _buildDynamicMeHeader(DynamicComponentNode component, bool isDark) {
    final childTypes = _meChildren(component).map((item) => item.type).toSet();

    if (childTypes.isEmpty) {
      return _buildProfileHeader(isDark);
    }

    final showAvatar = childTypes.contains('me_profile_avatar');
    final showName = childTypes.contains('me_profile_name');
    final showSubtitle = childTypes.contains('me_profile_subtitle');
    final showSettings = childTypes.contains('me_settings_button');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          if (showAvatar)
            InkWell(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(50),
              child: _isLoadingProfile
                  ? CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primary.withOpacity(0.3),
                      child: const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : _buildAvatar(),
            ),

          if (showAvatar) const SizedBox(width: 14),

          if (showName || showSubtitle)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showName)
                    Text(
                      'Hi, $_username',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  if (showSubtitle) ...[
                    const SizedBox(height: 5),
                    Text(
                      'HYELL Wallet',
                      style: TextStyle(
                        color: isDark
                            ? Colors.white70
                            : AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),

          if (showSettings)
            IconButton(
              onPressed: _openSettings,
              icon: Icon(
                Icons.settings_outlined,
                color: isDark ? Colors.white : AppColors.textPrimary,
                size: 28,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDynamicSecurityCard(
    DynamicComponentNode component,
    bool isDark,
  ) {
    final childTypes = _meChildren(component).map((item) => item.type).toSet();

    if (childTypes.isEmpty) {
      return _buildSecurityCard();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primarySoft, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        onTap: _openSecurityTips,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            if (childTypes.contains('me_security_tips_icon')) ...[
              const Text('🛡️', style: TextStyle(fontSize: 25)),
              const SizedBox(width: 12),
            ],

            if (childTypes.contains('me_security_tips_title') ||
                childTypes.contains('me_security_tips_description'))
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Security Tips',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Learn how to protect your HYELL account and funds.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

            if (childTypes.contains('me_security_tips_button'))
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'View',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicMeComponent(
    DynamicComponentNode component,
    Widget children,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = _meProperty(component, 'title', component.label);

    final subtitle = _meProperty(component, 'subtitle', '');

    switch (component.type) {
      case 'me_header':
        return _buildDynamicMeHeader(component, isDark);

      case 'me_profile_avatar':
        return InkWell(
          onTap: _openProfile,
          borderRadius: BorderRadius.circular(50),
          child: _buildAvatar(),
        );

      case 'me_profile_name':
        return Text(
          'Hi, $_username',
          style: TextStyle(
            color: isDark ? Colors.white : AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        );

      case 'me_profile_subtitle':
        return Text(
          'HYELL Wallet',
          style: TextStyle(
            color: isDark ? Colors.white70 : AppColors.textSecondary,
            fontSize: 14,
          ),
        );

      case 'me_settings_button':
        return IconButton(
          onPressed: _openSettings,
          icon: Icon(
            Icons.settings_outlined,
            color: isDark ? Colors.white : AppColors.textPrimary,
            size: 28,
          ),
        );

      case 'me_security_tips_card':
        return _buildDynamicSecurityCard(component, isDark);

      case 'me_security_tips_icon':
        return const Text('🛡️', style: TextStyle(fontSize: 25));

      case 'me_security_tips_title':
        return Text(
          _meProperty(component, 'title', 'Security Tips'),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        );

      case 'me_security_tips_description':
        return Text(
          _meProperty(
            component,
            'description',
            'Learn how to protect your HYELL account and funds.',
          ),
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        );

      case 'me_security_tips_button':
        return TextButton(
          onPressed: _openSecurityTips,
          child: Text(_meProperty(component, 'button_text', 'View')),
        );

      case 'me_menu_group':
        if (_meChildren(component).isEmpty) {
          return _buildFirstMenu(isDark);
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(children: [children]),
        );

      case 'me_menu_item':
        final itemTitle = _meProperty(
          component,
          'title',
          component.label.isEmpty ? 'Account option' : component.label,
        );

        return _menuItem(
          icon: _meMenuIcon(itemTitle),
          title: itemTitle,
          subtitle: _meProperty(component, 'subtitle', ''),
          isDark: isDark,
          isDestructive: itemTitle.toLowerCase() == 'log out',
          onTap: () => _openMeMenuItem(itemTitle),
        );

      case 'me_logout_button':
        return _menuItem(
          icon: Icons.logout_rounded,
          title: _meProperty(component, 'title', 'Log out'),
          subtitle: _meProperty(
            component,
            'subtitle',
            'Sign out of your HYELL account',
          ),
          isDark: isDark,
          isDestructive: true,
          onTap: _confirmLogout,
        );

      case 'me_menu_icon':
      case 'me_menu_title':
      case 'me_menu_subtitle':
      case 'me_menu_chevron':
        return const SizedBox.shrink();

      default:
        return children;
    }
  }

  Widget _buildLegacyMeContent(bool isDark) {
    return Column(
      children: [
        _buildProfileHeader(isDark),
        const SizedBox(height: 12),
        _buildSecurityCard(),
        const SizedBox(height: 20),
        _buildFirstMenu(isDark),
        const SizedBox(height: 20),
        _buildSecondMenu(isDark),
        const SizedBox(height: 140),
      ],
    );
  }

  // ---------------------------------------------------------
  // MAIN SCREEN
  // ---------------------------------------------------------

  @override
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final components = _dynamicUIConfig?.me.components ?? [];

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0F1916)
          : const Color(0xFFF8FAF9),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: components.isNotEmpty
              ? DynamicComponentRenderer(
                  components: components,
                  componentBuilder: _buildDynamicMeComponent,
                  fallback: _buildLegacyMeContent(isDark),
                )
              : _buildLegacyMeContent(isDark),
        ),
      ),
    );
  }
}
