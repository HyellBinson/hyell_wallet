import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../screens/home/home_screen.dart';
import '../screens/rewards/rewards_screen.dart';
import '../screens/data/data_screen.dart';
import '../screens/activity/activity_screen.dart';
import '../screens/me profile/me_screen.dart';
import '../core/constants/app_colors.dart';
import '../widgets/campaign_navigation.dart';

import '../services/referral_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../screens/airtime/airtime_screen.dart';
import '../screens/more/more_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  bool _isCheckingProfile = true;
  bool _profileComplete = false;

  bool _campaignLoading = false;
  bool _campaignChecked = false;
  bool _showDashboardCampaign = false;

  bool _campaignDismissedThisSession = false;

  ReferralCampaign? _dashboardCampaign;

  String _username = '';
  String _email = '';
  String? _profileError;

  late final List<Widget> _pages = [
    HomeScreen(onOpenMore: _openMoreScreen),
    const RewardsScreen(),
    const DataScreen(),
    const ActivityScreen(),
    const MeScreen(),
  ];

  Future<void> _openDashboardCampaignDestination() async {
    final destination =
        _dashboardCampaign?.dashboardDestination.trim().toLowerCase() ?? 'none';

    if (!mounted || destination == 'none' || destination.isEmpty) {
      return;
    }

    const supportedDestinations = {
      'home',
      'rewards',
      'airtime',
      'data',
      'activity',
      'profile',
      'me',
    };

    if (!supportedDestinations.contains(destination)) {
      debugPrint('HYELL: Unsupported dashboard destination: $destination');
      return;
    }

    await _dismissDashboardCampaign();

    if (!mounted) return;

    if (destination == 'airtime') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AirtimeScreen()));
      return;
    }

    _navigateCampaign(destination);
  }

  Future<void> _openMoreScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MoreScreen(
          onNavigateTab: (index) {
            Navigator.of(context).pop();

            if (!mounted) return;

            setState(() {
              _currentIndex = index;
            });
          },
          onOpenAirtime: () {
            Navigator.of(context).pop();

            if (!mounted) return;

            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AirtimeScreen()));
          },
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _checkProfile();
  }

  Future<void> _checkProfile() async {
    if (!mounted) return;

    setState(() {
      _isCheckingProfile = true;
      _profileError = null;
    });

    try {
      final profile = await AuthService.getMe();

      if (!mounted) return;

      setState(() {
        _profileComplete = profile['profile_complete'] == true;
        _username = profile['username']?.toString() ?? '';
        _email = profile['email']?.toString() ?? '';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _profileError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isCheckingProfile = false);

        if (_profileComplete) {
          await _loadDashboardCampaign();
        }
      }
    }
  }

  Future<void> _loadDashboardCampaign() async {
    if (!mounted || !_profileComplete) return;
    if (_campaignLoading || _campaignChecked) return;
    if (_campaignDismissedThisSession) return;

    _campaignLoading = true;

    try {
      final campaign = await ReferralService.getActiveCampaign();

      if (!mounted) return;

      _campaignChecked = true;

      if (campaign == null ||
          !campaign.showOnDashboard ||
          campaign.imageUrl.isEmpty ||
          campaign.id.isEmpty) {
        return;
      }

      if (_campaignDismissedThisSession) return;

      setState(() {
        _dashboardCampaign = campaign;
        _showDashboardCampaign = true;
      });
    } catch (e) {
      debugPrint('HYELL DASHBOARD CAMPAIGN ERROR: $e');
    } finally {
      _campaignLoading = false;
    }
  }

  Future<void> _dismissDashboardCampaign() async {
    if (!mounted) return;

    _campaignDismissedThisSession = true;

    setState(() {
      _showDashboardCampaign = false;
      _dashboardCampaign = null;
    });
  }

  void _navigateCampaign(String destination) {
    final normalized = destination.trim().toLowerCase();

    const destinations = {
      'home': 0,
      'rewards': 1,
      'data': 2,
      'activity': 3,
      'me': 4,
      'profile': 4,
    };

    final index = destinations[normalized];

    if (index == null) {
      debugPrint('HYELL: Unknown campaign destination: $destination');
      return;
    }

    if (!mounted) return;

    setState(() {
      _currentIndex = index;
    });
  }

  Widget _buildWalletShell() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          CampaignNavigation(
            onNavigate: _navigateCampaign,
            child: IndexedStack(index: _currentIndex, children: _pages),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 30,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isDark ? AppColors.dividerDark : AppColors.divider,
                  width: 1,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    icon: Image.asset(
                      'assets/images/nav_icon.png',
                      width: 30,
                      height: 30,
                    ),
                    label: 'Home',
                    isSelected: _currentIndex == 0,
                    onTap: () => setState(() => _currentIndex = 0),
                  ),
                  _NavItem(
                    icon: const Icon(Icons.diamond_rounded),
                    label: 'Rewards',
                    isSelected: _currentIndex == 1,
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                  _NavItem(
                    icon: const Icon(Icons.wifi),
                    label: 'Data',
                    isSelected: _currentIndex == 2,
                    onTap: () => setState(() => _currentIndex = 2),
                  ),
                  _NavItem(
                    icon: const Icon(Icons.receipt_long),
                    label: 'Activity',
                    isSelected: _currentIndex == 3,
                    onTap: () => setState(() => _currentIndex = 3),
                  ),
                  _NavItem(
                    icon: const Icon(Icons.person_2_rounded),
                    label: 'Me',
                    isSelected: _currentIndex == 4,
                    onTap: () => setState(() => _currentIndex = 4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOverlay() {
    if (_isCheckingProfile) {
      return const SizedBox.shrink();
    }

    if (_profileComplete) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: Stack(
        children: [
          // Blur the dashboard behind the onboarding popup.
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: Container(color: Colors.black.withValues(alpha: 0.48)),
            ),
          ),

          // Prevent interaction with the dashboard.
          Positioned.fill(
            child: ModalBarrier(color: Colors.transparent, dismissible: false),
          ),

          Center(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _profileError != null
                    ? _ProfileErrorCard(
                        message: _profileError!,
                        onRetry: _checkProfile,
                      )
                    : _ProfileSetupModal(
                        initialUsername: _username,
                        initialEmail: _email,
                        needsEmailVerification:
                            _username.isNotEmpty && _email.isNotEmpty,
                        onComplete: _checkProfile,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCampaignOverlay() {
    if (_isCheckingProfile ||
        !_profileComplete ||
        !_showDashboardCampaign ||
        _dashboardCampaign == null) {
      return const SizedBox.shrink();
    }

    final campaign = _dashboardCampaign!;

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Light blur and dimmed background.
            Positioned.fill(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                child: Container(color: Colors.black.withValues(alpha: 0.35)),
              ),
            ),

            const Positioned.fill(
              child: ModalBarrier(
                color: Colors.transparent,
                dismissible: false,
              ),
            ),

            Center(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 300,
                      maxHeight: MediaQuery.of(context).size.height * 0.60,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: GestureDetector(
                            onTap:
                                campaign.dashboardDestination
                                        .trim()
                                        .toLowerCase() ==
                                    'none'
                                ? null
                                : _openDashboardCampaignDestination,
                            child: CachedNetworkImage(
                              imageUrl: campaign.imageUrl,
                              fit: BoxFit.contain,
                              width: double.infinity,
                              placeholder: (context, url) => const SizedBox(
                                height: 250,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) {
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted && _showDashboardCampaign) {
                                    _dismissDashboardCampaign();
                                  }
                                });

                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),

                        Positioned(
                          top: 10,
                          right: 10,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.65),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _dismissDashboardCampaign,
                              child: const Padding(
                                padding: EdgeInsets.all(9),
                                child: Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 23,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _buildWalletShell(),
        _buildDashboardCampaignOverlay(),
        _buildProfileOverlay(),
      ],
    );
  }
}

class _ProfileSetupModal extends StatefulWidget {
  final String initialUsername;
  final String initialEmail;
  final bool needsEmailVerification;
  final Future<void> Function() onComplete;

  const _ProfileSetupModal({
    required this.initialUsername,
    required this.initialEmail,
    required this.needsEmailVerification,
    required this.onComplete,
  });

  @override
  State<_ProfileSetupModal> createState() => _ProfileSetupModalState();
}

class _ProfileSetupModalState extends State<_ProfileSetupModal> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  final _otpController = TextEditingController();

  bool _showVerification = false;
  bool _isSubmitting = false;
  bool _isVerifying = false;
  bool _isResending = false;

  String? _error;
  String? _message;

  @override
  void initState() {
    super.initState();

    _usernameController = TextEditingController(text: widget.initialUsername);

    _emailController = TextEditingController(text: widget.initialEmail);

    _showVerification = widget.needsEmailVerification;
  }

  Future<void> _submitProfile() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _error = null;
      _message = null;
    });

    try {
      final result = await AuthService.completeProfile(
        username: _usernameController.text,
        email: _emailController.text,
      );

      if (!mounted) return;

      if (result['email_verification_required'] == true) {
        setState(() {
          _showVerification = true;
          _message = 'We sent a verification code to your email.';
        });
      } else {
        await widget.onComplete();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  // Automatically called as soon as the sixth digit is entered.
  Future<void> _verifyAutomatically(String value) async {
    if (value.length != 6 || _isVerifying) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isVerifying = true;
      _error = null;
      _message = 'Verifying your email...';
    });

    try {
      final result = await AuthService.verifyEmail(otp: value);

      if (!mounted) return;

      if (result['email_verified'] != true) {
        throw Exception('Email verification could not be confirmed.');
      }

      await widget.onComplete();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _message = null;

        // Clear the code so the user can enter it again.
        _otpController.clear();
      });
    } finally {
      if (mounted) {
        setState(() => _isVerifying = false);
      }
    }
  }

  Future<void> _resendCode() async {
    setState(() {
      _isResending = true;
      _error = null;
      _message = null;
    });

    try {
      final result = await AuthService.resendEmailVerification();

      if (!mounted) return;

      setState(() {
        _message =
            result['message']?.toString() ??
            'A new verification code has been sent.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: theme.colorScheme.surface,
      elevation: 24,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Icon(
                  _showVerification
                      ? Icons.mark_email_read_rounded
                      : Icons.person_add_alt_1_rounded,
                  color: AppColors.primary,
                  size: 29,
                ),
              ),

              const SizedBox(height: 18),

              Text(
                _showVerification
                    ? 'Verify your email'
                    : 'Complete your profile',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                _showVerification
                    ? 'Enter the 6-digit code sent to your email address.'
                    : 'Just a few details to finish setting up your HYELL account.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 24),

              if (!_showVerification) ...[
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ModalLabel('Username'),
                      const SizedBox(height: 7),
                      TextFormField(
                        controller: _usernameController,
                        textCapitalization: TextCapitalization.none,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9_]'),
                          ),
                          LengthLimitingTextInputFormatter(30),
                        ],
                        decoration: _modalInputDecoration(
                          context,
                          hint: 'e.g. hyell_user',
                          prefix: Icons.alternate_email_rounded,
                        ),
                        validator: (value) {
                          final username = value?.trim() ?? '';

                          if (!RegExp(
                            r'^[a-zA-Z0-9_]{3,30}$',
                          ).hasMatch(username)) {
                            return 'Use 3–30 letters, numbers or underscores.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 17),

                      const _ModalLabel('Email address'),
                      const SizedBox(height: 7),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textCapitalization: TextCapitalization.none,
                        decoration: _modalInputDecoration(
                          context,
                          hint: 'you@example.com',
                          prefix: Icons.email_outlined,
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';

                          if (!RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(email)) {
                            return 'Enter a valid email address.';
                          }

                          return null;
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 17),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Your username will help create your unique HYELL referral identity.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submitProfile,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 21,
                            width: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Continue',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ] else ...[
                Text(
                  _emailController.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 19),

                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  autofocus: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onChanged: _verifyAutomatically,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 12,
                  ),
                  decoration: _modalInputDecoration(context, hint: '------')
                      .copyWith(
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 18,
                        ),
                      ),
                ),

                const SizedBox(height: 12),

                if (_isVerifying)
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Verifying automatically...',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  )
                else
                  TextButton(
                    onPressed: _isResending ? null : _resendCode,
                    child: _isResending
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Didn’t receive a code? Resend',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
              ],

              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                  ),
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],

              const SizedBox(height: 13),

              Text(
                'Your account security matters to us.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ProfileErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.grey),
            const SizedBox(height: 14),
            const Text(
              'Could not load your profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 9),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class _ModalLabel extends StatelessWidget {
  final String text;

  const _ModalLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    );
  }
}

InputDecoration _modalInputDecoration(
  BuildContext context, {
  required String hint,
  IconData? prefix,
}) {
  final theme = Theme.of(context);

  return InputDecoration(
    hintText: hint,
    prefixIcon: prefix == null ? null : Icon(prefix),
    filled: true,
    fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
      alpha: 0.35,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: 0.4)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );
}

class _NavItem extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  Widget _buildIcon(BuildContext context) {
    final iconColor = isSelected ? AppColors.primary : AppColors.textSecondary;

    if (icon is Icon) {
      final originalIcon = icon as Icon;

      return Icon(originalIcon.icon, size: 23, color: iconColor);
    }

    return ColorFiltered(
      colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
      child: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSlide(
            offset: isSelected ? const Offset(0, -0.30) : Offset.zero,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: _buildIcon(context),
          ),
          const SizedBox(height: 4),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}
