import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/core/utils/nigerian_phone.dart';
import 'package:hyell_wallet/services/auth_service.dart';
import 'package:hyell_wallet/widgets/hyell_loader.dart';

class ForgotLoginPinScreen extends StatefulWidget {
  final String initialPhone;

  const ForgotLoginPinScreen({super.key, this.initialPhone = ''});

  @override
  State<ForgotLoginPinScreen> createState() => _ForgotLoginPinScreenState();
}

class _ForgotLoginPinScreenState extends State<ForgotLoginPinScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _phoneController;

  final _otpController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _otpSent = false;
  bool _isLoading = false;
  bool _obscurePin = true;
  bool _obscureConfirmPin = true;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: widget.initialPhone.startsWith('0')
          ? widget.initialPhone.substring(1)
          : widget.initialPhone,
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.requestLoginPinRecoveryOtp(
        phone: _phoneController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _otpSent = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'If your account is eligible, a verification code will be sent to your registered email.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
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

  Future<void> _recoverPin() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_pinController.text != _confirmPinController.text) {
      setState(() {
        _errorMessage = 'Your new PINs do not match.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.recoverLoginPin(
        phone: _phoneController.text.trim(),
        otp: _otpController.text.trim(),
        newPin: _pinController.text.trim(),
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppColors.primary,
            size: 48,
          ),
          title: const Text('PIN Reset Successful'),
          content: const Text(
            'Your HYELL Login PIN has been updated. '
            'You can now log in using your new PIN.',
            textAlign: TextAlign.center,
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                  Navigator.pop(context);
                },
                child: const Text('Back to Login'),
              ),
            ),
          ],
        ),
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

  String _friendlyError(Object error) {
    final message = error.toString().replaceFirst('Exception: ', '');

    return message.isEmpty
        ? 'Something went wrong. Please try again.'
        : message;
  }

  InputDecoration _decoration({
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
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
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
    );
  }

  Widget _errorBox() {
    if (_errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: AppColors.error, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Recover Login PIN'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: HyellLoader(
                  size: 90,
                  showLabel: true,
                  label: 'Please wait...',
                  color: AppColors.primary,
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.primarySoftDark
                                    : AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: const Icon(
                                Icons.lock_reset_rounded,
                                color: AppColors.primary,
                                size: 38,
                              ),
                            ),
                          ),

                          const SizedBox(height: 26),

                          Text(
                            _otpSent
                                ? 'Create a new PIN'
                                : 'Forgot your Login PIN?',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            _otpSent
                                ? 'Enter the verification code sent to your registered email and create a new six-digit Login PIN.'
                                : 'Enter the phone number linked to your HYELL account. We will send a verification code to your registered email.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.6,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),

                          const SizedBox(height: 32),

                          const Text(
                            'Phone number',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),

                          const SizedBox(height: 9),

                          TextFormField(
                            controller: _phoneController,
                            enabled: !_otpSent,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: _decoration(
                              hint: '8111112222',
                              icon: Icons.phone_rounded,
                            ).copyWith(prefixText: '+234 '),
                            validator: NigerianPhone.validate,
                          ),

                          if (_otpSent) ...[
                            const SizedBox(height: 22),

                            const Text(
                              'Verification code',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),

                            const SizedBox(height: 9),

                            TextFormField(
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              decoration: _decoration(
                                hint: 'Enter 6-digit code',
                                icon: Icons.verified_user_outlined,
                              ),
                              validator: (value) {
                                if ((value ?? '').length != 6) {
                                  return 'Enter the six-digit verification code.';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 22),

                            const Text(
                              'New Login PIN',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),

                            const SizedBox(height: 9),

                            TextFormField(
                              controller: _pinController,
                              keyboardType: TextInputType.number,
                              obscureText: _obscurePin,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              decoration: _decoration(
                                hint: 'Create a 6-digit PIN',
                                icon: Icons.lock_outline_rounded,
                                suffixIcon: IconButton(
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
                                if ((value ?? '').length != 6) {
                                  return 'Your PIN must contain 6 digits.';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 22),

                            const Text(
                              'Confirm new PIN',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),

                            const SizedBox(height: 9),

                            TextFormField(
                              controller: _confirmPinController,
                              keyboardType: TextInputType.number,
                              obscureText: _obscureConfirmPin,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              decoration: _decoration(
                                hint: 'Confirm your new PIN',
                                icon: Icons.lock_reset_rounded,
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscureConfirmPin = !_obscureConfirmPin;
                                    });
                                  },
                                  icon: Icon(
                                    _obscureConfirmPin
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if ((value ?? '').length != 6) {
                                  return 'Confirm your six-digit PIN.';
                                }
                                return null;
                              },
                            ),
                          ],

                          const SizedBox(height: 20),

                          _errorBox(),

                          if (_errorMessage != null) const SizedBox(height: 16),

                          SizedBox(
                            height: 54,
                            child: FilledButton(
                              onPressed: _isLoading
                                  ? null
                                  : _otpSent
                                  ? _recoverPin
                                  : _requestOtp,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                _otpSent
                                    ? 'Reset Login PIN'
                                    : 'Send Verification Code',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),

                          if (_otpSent) ...[
                            const SizedBox(height: 14),

                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _otpSent = false;
                                  _errorMessage = null;
                                  _otpController.clear();
                                  _pinController.clear();
                                  _confirmPinController.clear();
                                });
                              },
                              child: const Text(
                                'Use another phone number',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 20),

                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              'Back to Login',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
