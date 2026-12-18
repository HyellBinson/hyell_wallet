import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/core/utils/nigerian_phone.dart';
import 'package:hyell_wallet/screens/auth/create_account_screen.dart';
import 'package:hyell_wallet/screens/main_shell.dart';
import 'package:hyell_wallet/services/auth_service.dart';
import 'package:hyell_wallet/widgets/hyell_loader.dart';
import 'package:hyell_wallet/screens/auth/forgot_login_pin_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _biometricEnabled = false;
  bool _isBiometricLoading = false;
  bool _obscurePin = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSavedPhone();
    _checkBiometricAvailability();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedPhone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPhone = prefs.getString('saved_phone');

      if (!mounted) return;

      if (savedPhone != null && savedPhone.startsWith('0')) {
        _phoneController.text = savedPhone.substring(1);
      }
    } catch (_) {
      // Saved phone is optional.
    }
  }

  Future<void> _checkBiometricAvailability() async {
    try {
      final enabled = await AuthService.isBiometricEnabled();

      if (!mounted) return;

      setState(() {
        _biometricEnabled = enabled;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _biometricEnabled = false;
      });
    }
  }

  // Normal PIN login.
  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.login(
        phone: NigerianPhone.toLocalFormat(_phoneController.text),
        loginPin: _pinController.text.trim(),
      );

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        'saved_phone',
        NigerianPhone.toLocalFormat(_phoneController.text),
      );

      // Offer fingerprint setup to users who have not enabled it.
      await _offerBiometricSetup();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = _friendlyError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Offer fingerprint setup after a successful normal login.
  Future<void> _offerBiometricSetup() async {
    try {
      final alreadyEnabled = await AuthService.isBiometricEnabled();

      if (alreadyEnabled || !mounted) return;

      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;

      if (!supported || !canCheck || !mounted) return;

      final shouldEnable = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.fingerprint_rounded,
                  color: AppColors.primary,
                  size: 30,
                ),
                SizedBox(width: 10),
                Expanded(child: Text('Enable Fingerprint Login')),
              ],
            ),
            content: const Text(
              'Would you like to use your fingerprint to log in '
              'to HYELL Wallet faster next time? '
              'You can also enable this later in Settings.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Not now'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Enable'),
              ),
            ],
          );
        },
      );

      if (shouldEnable != true || !mounted) return;

      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Verify your fingerprint to enable HYELL login.',
        biometricOnly: true,
      );

      if (!authenticated) return;

      await AuthService.setBiometricEnabled(true);

      if (!mounted) return;

      setState(() {
        _biometricEnabled = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fingerprint login successfully enabled!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on LocalAuthException catch (e) {
      // Biometric setup is optional. Never block normal login.
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.userRequestedFallback) {
        return;
      }
    } catch (_) {
      // If setup fails, normal login must still continue.
    }
  }

  // Fingerprint login for users who previously enabled it.
  Future<void> _loginWithBiometrics() async {
    if (_isBiometricLoading || _isLoading) return;

    setState(() {
      _isBiometricLoading = true;
      _errorMessage = null;
    });

    try {
      final enabled = await AuthService.isBiometricEnabled();

      if (!enabled) {
        if (!mounted) return;

        setState(() {
          _biometricEnabled = false;
          _errorMessage =
              'Fingerprint login is not enabled. Please log in with your PIN.';
        });

        return;
      }

      final token = await AuthService.getAccessToken();

      if (token == null || token.isEmpty) {
        // Remove the stale biometric preference.
        await AuthService.setBiometricEnabled(false);

        if (!mounted) return;

        setState(() {
          _biometricEnabled = false;
          _errorMessage =
              'Your saved login session has expired. Please log in with your PIN.';
        });

        return;
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Verify your fingerprint to access HYELL Wallet.',
        biometricOnly: true,
      );

      // The user cancelled or authentication did not succeed.
      if (!authenticated) {
        if (!mounted) return;

        setState(() {
          _errorMessage =
              'Fingerprint verification was cancelled. You can try again or log in with your PIN.';
        });

        return;
      }

      // Validate the stored session against the backend.
      // Validate the stored session against the backend.
      try {
        await AuthService.getMe();
      } catch (error) {
        if (!mounted) return;

        final stillEnabled = await AuthService.isBiometricEnabled();

        if (!mounted) return;

        setState(() {
          _biometricEnabled = stillEnabled;
          _errorMessage = _friendlyError(error);
        });

        return;
      }

      // Register this device for push notifications.
      try {
        await AuthService.registerCurrentPushDevice();
      } catch (error) {
        // Push registration should not prevent a user from logging in.
        debugPrint('Push device registration failed: $error');
      }

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } on LocalAuthException catch (e) {
      if (!mounted) return;

      final code = e.code.toString();

      String message;

      if (code.toLowerCase().contains('cancel') ||
          code.toLowerCase().contains('fallback')) {
        message =
            'Fingerprint verification was cancelled. You can try again or log in with your PIN.';
      } else if (code.toLowerCase().contains('lockout')) {
        message =
            'Fingerprint authentication is temporarily locked. Please log in with your PIN.';
      } else {
        message =
            'We could not verify your fingerprint. Please try again or log in with your PIN.';
      }

      setState(() {
        _errorMessage = message;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = _friendlyError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isBiometricLoading = false;
        });
      }
    }
  }

  String _friendlyError(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    final lower = raw.toLowerCase();

    // Network and connection errors.
    if (lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('connection timed out') ||
        lower.contains('network is unreachable') ||
        lower.contains('no address associated with hostname') ||
        lower.contains('timed out') ||
        lower.contains('handshakeexception')) {
      return 'Unable to connect to HYELL Wallet. Please check your internet connection and try again.';
    }

    // Biometric errors.
    if (lower.contains('localauthexception')) {
      return 'Fingerprint verification was unsuccessful. Please try again or log in with your PIN.';
    }

    if (raw.isEmpty || raw == 'null') {
      return 'Something went wrong. Please try again.';
    }

    return raw;
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark ? AppColors.surfaceDark : AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? AppColors.dividerDark : AppColors.divider,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDark ? AppColors.dividerDark : AppColors.divider,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: HyellLoader(
                  size: 90,
                  showLabel: true,
                  label: 'Logging in...',
                  color: AppColors.primary,
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.primarySoftDark
                                  : AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Image.asset(
                              'assets/images/hyell_logo.png',
                              width: 36,
                              height: 36,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        Text(
                          'Welcome back',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          'Log in to your HYELL Wallet and keep '
                          'your everyday payments within reach.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.6,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                        ),

                        const SizedBox(height: 36),

                        Text(
                          'Phone number',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 9),

                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.telephoneNumber],
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: _inputDecoration(
                            hint: '8111112222',
                            icon: Icons.phone_rounded,
                          ).copyWith(prefixText: '+234 '),
                          validator: NigerianPhone.validate,
                        ),

                        const SizedBox(height: 22),

                        Text(
                          '6-digit login PIN',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 9),

                        TextFormField(
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          obscureText: _obscurePin,
                          autofillHints: const [AutofillHints.password],
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          onFieldSubmitted: (_) => _login(),
                          decoration: _inputDecoration(
                            hint: 'Enter your 6-digit PIN',
                            icon: Icons.lock_outline_rounded,
                            suffixIcon: IconButton(
                              tooltip: _obscurePin ? 'Show PIN' : 'Hide PIN',
                              onPressed: () {
                                setState(() {
                                  _obscurePin = !_obscurePin;
                                });
                              },
                              icon: Icon(
                                _obscurePin
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            final pin = value?.trim() ?? '';

                            if (pin.length != 6) {
                              return 'Your login PIN must contain 6 digits.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 18),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ForgotLoginPinScreen(
                                          initialPhone:
                                              NigerianPhone.toLocalFormat(
                                                _phoneController.text.trim(),
                                              ),
                                        ),
                                      ),
                                    );
                                  },
                            child: const Text(
                              'Forgot Login PIN?',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.error.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.error,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // Normal PIN login button.
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton(
                            onPressed: _isLoading ? null : _login,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: AppColors.primary
                                  .withValues(alpha: 0.6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Log In',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),

                        // Biometric login button.
                        if (_biometricEnabled) ...[
                          const SizedBox(height: 16),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: _isBiometricLoading
                                  ? null
                                  : _loginWithBiometrics,
                              icon: _isBiometricLoading
                                  ? const SizedBox(
                                      width: 19,
                                      height: 19,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.fingerprint_rounded,
                                      size: 25,
                                    ),
                              label: Text(
                                _isBiometricLoading
                                    ? 'Authenticating...'
                                    : 'Use Fingerprint',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(
                                  color: AppColors.primary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 26),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                "Don't have a HYELL account?",
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const CreateAccountScreen(),
                                        ),
                                      );
                                    },
                              child: const Text(
                                'Create account',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 7,
                          runSpacing: 4,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 16,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                            Text(
                              'Your account is protected by HYELL.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
