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

  @override
  void initState() {
    super.initState();
    _loadProfile();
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

  // ---------------------------------------------------------
  // MAIN SCREEN
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0F1916)
          : const Color(0xFFF8FAF9),

      body: SafeArea(
        child: Column(
          children: [
            // FIXED HEADER:
            // Profile picture, username and settings stay in place.
            _buildProfileHeader(isDark),

            // ONLY THIS SECTION SCROLLS.
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    _buildSecurityCard(),

                    const SizedBox(height: 20),

                    _buildFirstMenu(isDark),

                    const SizedBox(height: 20),

                    _buildSecondMenu(isDark),

                    // Extra scrolling space so Logout can be
                    // moved fully above the bottom navigation.
                    const SizedBox(height: 140),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
