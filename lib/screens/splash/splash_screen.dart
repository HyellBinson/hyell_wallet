import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/screens/auth/login_screen.dart';
import 'package:hyell_wallet/screens/main_shell.dart';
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

  Future<void> _navigateAfterSplash() async {
    if (_isNavigating) return;
    _isNavigating = true;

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
        }
      }
    } catch (_) {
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
