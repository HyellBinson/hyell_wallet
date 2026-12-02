import 'package:flutter/material.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/services/auth_service.dart';

import '../auth/change_login_pin_screen.dart';
import '../auth/change_pin_screen.dart';
import '../auth/biometric_screen.dart';

class SecurityCenterScreen extends StatefulWidget {
  const SecurityCenterScreen({super.key});

  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}

class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  bool _isLoading = true;
  bool _hasTransactionPin = false;
  bool _biometricEnabled = false;

  String _email = '';
  String _phone = '';

  bool? _emailVerified;
  bool? _phoneVerified;

  @override
  void initState() {
    super.initState();
    _loadSecurityData();
  }

  // ---------------------------------------------------------
  // LOAD SECURITY INFORMATION
  // ---------------------------------------------------------

  Future<void> _loadSecurityData() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        AuthService.getMe(),
        AuthService.hasTransactionPin(),
        AuthService.isBiometricEnabled(),
      ]);

      final user = results[0] as Map<String, dynamic>;

      if (!mounted) return;

      setState(() {
        _hasTransactionPin = results[1] as bool;
        _biometricEnabled = results[2] as bool;

        _email = (user['email'] ?? '').toString();
        _phone = (user['phone'] ?? '').toString();

        _emailVerified = _readVerificationStatus(user, [
          'email_verified',
          'is_email_verified',
        ]);

        _phoneVerified = _readVerificationStatus(user, [
          'phone_verified',
          'is_phone_verified',
        ]);

        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not load all security information.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  bool? _readVerificationStatus(Map<String, dynamic> user, List<String> keys) {
    for (final key in keys) {
      if (user.containsKey(key)) {
        final value = user[key];

        if (value is bool) return value;

        if (value == 1 || value == 'true') return true;
        if (value == 0 || value == 'false') return false;
      }
    }

    return null;
  }

  // ---------------------------------------------------------
  // NAVIGATION
  // ---------------------------------------------------------

  Future<void> _openScreen(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

    if (!mounted) return;

    await _loadSecurityData();
  }

  // ---------------------------------------------------------
  // SECURITY STATUS
  // ---------------------------------------------------------

  Widget _statusBadge({required String label, required bool active}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: active
            ? Colors.green.withOpacity(0.12)
            : Colors.orange.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? Colors.green : Colors.orange,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _verificationStatus(bool? verified, {required bool hasValue}) {
    if (!hasValue) {
      return _statusBadge(label: 'Not provided', active: false);
    }

    if (verified == true) {
      return _statusBadge(label: 'Verified', active: true);
    }

    if (verified == false) {
      return _statusBadge(label: 'Not verified', active: false);
    }

    return _statusBadge(label: 'Status unavailable', active: false);
  }

  // ---------------------------------------------------------
  // SECURITY MENU ITEM
  // ---------------------------------------------------------

  Widget _securityItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 5),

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

            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondary,
                ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // SECTION TITLE
  // ---------------------------------------------------------

  Widget _sectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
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

    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.background;

    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: Text(
          'Security Center',
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        backgroundColor: backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadSecurityData,
            tooltip: 'Refresh security information',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),

      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadSecurityData,
          child: _isLoading
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                )
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  children: [
                    // SECURITY OVERVIEW
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primarySoft, AppColors.primary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.35),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.shield_outlined,
                              color: AppColors.textPrimary,
                              size: 32,
                            ),
                          ),

                          const SizedBox(width: 14),

                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your security matters',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                SizedBox(height: 5),

                                Text(
                                  'Manage your HYELL account protection and keep your funds safe.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // LOGIN SECURITY
                    _sectionTitle('LOGIN SECURITY', isDark),

                    Container(
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          _securityItem(
                            icon: Icons.password_rounded,
                            title: 'Login PIN',
                            subtitle: 'Change your 6-digit login PIN',
                            isDark: isDark,
                            onTap: () =>
                                _openScreen(const ChangeLoginPinScreen()),
                          ),

                          Divider(
                            height: 1,
                            indent: 74,
                            color: isDark
                                ? AppColors.divider.withOpacity(0.3)
                                : AppColors.divider,
                          ),

                          _securityItem(
                            icon: Icons.fingerprint_rounded,
                            title: 'Biometric Authentication',
                            subtitle:
                                'Secure HYELL with fingerprint or face unlock',
                            isDark: isDark,
                            onTap: () => _openScreen(const BiometricScreen()),
                            trailing: _statusBadge(
                              label: _biometricEnabled ? 'Enabled' : 'Disabled',
                              active: _biometricEnabled,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // TRANSACTION SECURITY
                    _sectionTitle('TRANSACTION SECURITY', isDark),

                    Container(
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          _securityItem(
                            icon: Icons.lock_outline_rounded,
                            title: 'Transaction PIN',
                            subtitle: 'Change your 4-digit transaction PIN',
                            isDark: isDark,
                            onTap: () => _openScreen(const ChangePinScreen()),
                            trailing: _statusBadge(
                              label: _hasTransactionPin ? 'Set up' : 'Not set',
                              active: _hasTransactionPin,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ACCOUNT VERIFICATION
                    _sectionTitle('ACCOUNT VERIFICATION', isDark),

                    Container(
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          _securityItem(
                            icon: Icons.email_outlined,
                            title: 'Email Address',
                            subtitle: _email.isEmpty
                                ? 'No email address found'
                                : _email,
                            isDark: isDark,
                            onTap: () {},
                            trailing: _verificationStatus(
                              _emailVerified,
                              hasValue: _email.isNotEmpty,
                            ),
                          ),

                          Divider(
                            height: 1,
                            indent: 74,
                            color: isDark
                                ? AppColors.divider.withOpacity(0.3)
                                : AppColors.divider,
                          ),

                          _securityItem(
                            icon: Icons.phone_android_rounded,
                            title: 'Phone Number',
                            subtitle: _phone.isEmpty
                                ? 'No phone number found'
                                : _phone,
                            isDark: isDark,
                            onTap: () {},
                            trailing: _verificationStatus(
                              _phoneVerified,
                              hasValue: _phone.isNotEmpty,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // SECURITY REMINDER
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceDark
                            : AppColors.primary.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.primary,
                            size: 22,
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              'Never share your login PIN, transaction PIN or verification codes with anyone, including someone claiming to be HYELL support.',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                                fontSize: 12,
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
}
