import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/screens/auth/login_screen.dart';
import 'package:hyell_wallet/screens/main_shell.dart';
import 'package:hyell_wallet/screens/update/app_update_screen.dart';
import 'package:hyell_wallet/services/app_update_service.dart';
import 'package:hyell_wallet/services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  final LocalAuthentication _localAuth = LocalAuthentication();

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  late AnimationController _loaderController;

  late Animation<double> _dotOneAnimation;
  late Animation<double> _dotTwoAnimation;
  late Animation<double> _dotThreeAnimation;

  bool _isNavigating = false;

  Future<void> _showOptionalUpdate(AppUpdateInfo update) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            update.title,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(update.message),
                if (update.releaseNotes != null &&
                    update.releaseNotes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    "What's new",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(update.releaseNotes!),
                ],
                const SizedBox(height: 12),
                Text(
                  'Version ${update.latestVersion} (${update.latestBuildNumber})',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Later'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final uri = Uri.tryParse(update.downloadUrl);

                if (uri != null && uri.scheme == 'https') {
                  try {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } catch (error) {
                    debugPrint('HYELL: Unable to open update URL: $error');
                  }
                }

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Update now'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _navigateAfterSplash() async {
    if (_isNavigating) return;
    _isNavigating = true;

    // Check for app updates before granting access to the wallet.
    try {
      final update = await AppUpdateService.checkForUpdate();

      if (!mounted) return;

      if (update != null && update.updateAvailable) {
        if (update.forceUpdate) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => AppUpdateScreen(update: update, mandatory: true),
            ),
          );

          return;
        }

        // Optional and pre-deadline scheduled updates.
        await _showOptionalUpdate(update);

        if (!mounted) return;
      }
    } catch (error) {
      // Update checks must never prevent normal startup.
      debugPrint('HYELL: Update startup check failed: $error');
    }

    Widget destination = const LoginScreen();

    try {
      final token = await AuthService.getAccessToken();

      if (token != null && token.isNotEmpty) {
        // Validate the saved session before granting access.
        await AuthService.getMe();

        final biometricEnabled = await AuthService.isBiometricEnabled();

        if (biometricEnabled) {
          final supported = await _localAuth.isDeviceSupported();

          if (supported) {
            final authenticated = await _localAuth.authenticate(
              localizedReason:
                  'Authenticate to securely access your HYELL Wallet.',
              biometricOnly: true,
            );

            if (authenticated) {
              destination = const MainShell();
            }
          }
        } else {
          destination = const MainShell();
        }
      }
    } catch (error) {
      debugPrint('HYELL: Session validation failed: $error');

      // If authentication fails or the session is invalid,
      // the user can continue with normal phone and PIN login.
      destination = const LoginScreen();
    }

    if (!mounted) return;

    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => destination));
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.7,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _loaderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _dotOneAnimation = Tween<double>(begin: 0.7, end: 1.3).animate(
      CurvedAnimation(
        parent: _loaderController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeInOut),
      ),
    );

    _dotTwoAnimation = Tween<double>(begin: 0.7, end: 1.3).animate(
      CurvedAnimation(
        parent: _loaderController,
        curve: const Interval(0.2, 0.55, curve: Curves.easeInOut),
      ),
    );

    _dotThreeAnimation = Tween<double>(begin: 0.7, end: 1.3).animate(
      CurvedAnimation(
        parent: _loaderController,
        curve: const Interval(0.4, 0.75, curve: Curves.easeInOut),
      ),
    );

    _controller.forward();
    _loaderController.repeat();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      _navigateAfterSplash();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _loaderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final logoSize = (constraints.maxWidth * 0.50).clamp(
                120.0,
                170.0,
              );

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      'assets/images/logo_icon.png',
                      width: logoSize,
                    ),
                  ),
                  const SizedBox(height: 32),
                  AnimatedBuilder(
                    animation: _loaderController,
                    builder: (context, child) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.scale(
                            scale: _dotOneAnimation.value,
                            child: child,
                          ),
                          const SizedBox(width: 8),
                          Transform.scale(
                            scale: _dotTwoAnimation.value,
                            child: child,
                          ),
                          const SizedBox(width: 8),
                          Transform.scale(
                            scale: _dotThreeAnimation.value,
                            child: child,
                          ),
                        ],
                      );
                    },
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
