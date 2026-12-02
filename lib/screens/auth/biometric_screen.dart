import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/services/auth_service.dart';

class BiometricScreen extends StatefulWidget {
  const BiometricScreen({super.key});

  @override
  State<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends State<BiometricScreen> {
  final LocalAuthentication _auth = LocalAuthentication();

  bool _biometricEnabled = false;
  bool _isChecking = true;
  bool _isSupported = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricPreference();
  }

  Future<void> _loadBiometricPreference() async {
    try {
      final results = await Future.wait([
        AuthService.isBiometricEnabled(),
        _auth.isDeviceSupported(),
      ]);

      if (!mounted) return;

      setState(() {
        _biometricEnabled = results[0] as bool;
        _isSupported = results[1] as bool;
        _isChecking = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isChecking = false;
        _isSupported = false;
      });
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_isChecking) return;

    // Disable biometric login.
    if (!value) {
      setState(() {
        _isChecking = true;
      });

      try {
        await AuthService.setBiometricEnabled(false);

        if (!mounted) return;

        setState(() {
          _biometricEnabled = false;
        });

        _showMessage('Biometric authentication disabled.');
      } catch (e) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
      } finally {
        if (mounted) {
          setState(() {
            _isChecking = false;
          });
        }
      }

      return;
    }

    // Check whether the device supports biometrics.
    setState(() {
      _isChecking = true;
    });

    try {
      final supported = await _auth.isDeviceSupported();

      if (!supported) {
        throw Exception(
          'Your device does not support biometric authentication.',
        );
      }

      final canCheck = await _auth.canCheckBiometrics;

      if (!canCheck) {
        throw Exception(
          'No enrolled biometric authentication is available. '
          'Set up your fingerprint in your phone settings first.',
        );
      }

      // Verify the user's fingerprint before enabling the feature.
      final authenticated = await _auth.authenticate(
        localizedReason:
            'Verify your fingerprint to enable HYELL biometric login.',
        biometricOnly: true,
      );

      if (!authenticated) {
        throw Exception('Fingerprint verification was not successful.');
      }

      // Save the preference securely.
      await AuthService.setBiometricEnabled(true);

      if (!mounted) return;

      setState(() {
        _biometricEnabled = true;
      });

      _showMessage('Biometric login successfully enabled!');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _biometricEnabled = false;
      });

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Biometric Authentication',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: _isChecking && !_isSupported
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 25),

                    // Fingerprint illustration.
                    Container(
                      height: 115,
                      width: 115,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(35),
                      ),
                      child: Icon(
                        Icons.fingerprint_rounded,
                        size: 75,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 25),

                    Text(
                      'Secure your HYELL Wallet',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Use your fingerprint or supported device biometrics '
                      'to securely access your wallet without entering '
                      'your login PIN every time.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.65,
                        ),
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Availability information.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isSupported
                                ? Icons.verified_user_rounded
                                : Icons.info_outline_rounded,
                            color: _isSupported
                                ? AppColors.primary
                                : Colors.orange,
                            size: 25,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isSupported
                                      ? 'Biometrics supported'
                                      : 'Biometrics unavailable',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _isSupported
                                      ? 'Your device supports biometric authentication.'
                                      : 'Check your device security settings and enrolled fingerprints.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Enable / disable switch.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 45,
                            width: 45,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.fingerprint_rounded,
                              color: AppColors.primary,
                              size: 27,
                            ),
                          ),

                          const SizedBox(width: 13),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Enable Biometric Login',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _biometricEnabled
                                      ? 'Fingerprint login is active.'
                                      : 'Use biometrics for future logins.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Switch.adaptive(
                            value: _biometricEnabled,
                            onChanged: _isChecking || !_isSupported
                                ? null
                                : _toggleBiometric,
                            activeTrackColor: AppColors.primary,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Security information.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.shield_rounded,
                                color: AppColors.primary,
                                size: 21,
                              ),
                              SizedBox(width: 9),
                              Text(
                                'Your security matters',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          Text(
                            '• Your fingerprint data stays on your device.\n'
                            '• HYELL does not store your fingerprint.\n'
                            '• Your login PIN remains available as a fallback.\n'
                            '• Logging out requires you to sign in again.',
                            style: TextStyle(height: 1.8, fontSize: 12),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),
                  ],
                ),
              ),
      ),
    );
  }
}
