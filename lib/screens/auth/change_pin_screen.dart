import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/services/auth_service.dart';

class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  final _formKey = GlobalKey<FormState>();

  final currentPinController = TextEditingController();
  final newPinController = TextEditingController();
  final confirmPinController = TextEditingController();
  final otpController = TextEditingController();

  bool _isLoading = false;
  bool _otpRequested = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _obscureOtp = true;

  @override
  void dispose() {
    currentPinController.dispose();
    newPinController.dispose();
    confirmPinController.dispose();
    otpController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _requestOtp({bool validateForm = true}) async {
    FocusScope.of(context).unfocus();

    if (validateForm && !_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await AuthService.requestTransactionPinChangeOtp(
        currentPin: currentPinController.text.trim(),
      );

      if (!mounted) return;

      setState(() => _otpRequested = true);

      _showMessage('Verification OTP sent to your email.');
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyAndChangePin() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await AuthService.verifyTransactionPinChange(
        currentPin: currentPinController.text.trim(),
        newPin: newPinController.text.trim(),
        otp: otpController.text.trim(),
      );

      if (!mounted) return;

      _showMessage('Your transaction PIN has been changed successfully.');

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _decoration(
    String label,
    bool isDark,
    bool obscure,
    VoidCallback toggle,
  ) {
    return InputDecoration(
      labelText: label,
      counterText: '',
      filled: true,
      fillColor: isDark ? AppColors.surfaceDark : AppColors.surface,
      suffixIcon: IconButton(
        onPressed: toggle,
        icon: Icon(
          obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _pinField({
    required TextEditingController controller,
    required String label,
    required bool isDark,
    required bool obscure,
    required VoidCallback toggle,
    required int length,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      obscureText: obscure,
      maxLength: length,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(length),
      ],
      validator: validator,
      decoration: _decoration(label, isDark, obscure, toggle),
    );
  }

  Widget _otpField(bool isDark) {
    return TextFormField(
      controller: otpController,
      keyboardType: TextInputType.number,
      obscureText: _obscureOtp,
      maxLength: 6,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      validator: (value) {
        if (!_otpRequested) return null;
        if (value == null || value.length != 6) {
          return 'Enter the 6-digit email OTP.';
        }
        return null;
      },
      decoration: InputDecoration(
        labelText: 'Email verification OTP',
        counterText: '',
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark : AppColors.surface,
        suffixIcon: IconButton(
          onPressed: () {
            setState(() => _obscureOtp = !_obscureOtp);
          },
          icon: Icon(
            _obscureOtp
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;

    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(
          'Change Transaction PIN',
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _otpRequested
                      ? 'Verify your email'
                      : 'Change your transaction PIN',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _otpRequested
                      ? 'We sent a 6-digit verification code to your verified email. Enter it below to complete your PIN change.'
                      : 'Enter your current transaction PIN and create a new one. We will send an OTP to your verified email.',
                  style: TextStyle(color: secondaryColor, fontSize: 14),
                ),
                const SizedBox(height: 30),

                _pinField(
                  controller: currentPinController,
                  label: 'Current Transaction PIN',
                  isDark: isDark,
                  obscure: _obscureCurrent,
                  toggle: () {
                    setState(() => _obscureCurrent = !_obscureCurrent);
                  },
                  length: 4,
                  validator: (value) {
                    if (value == null || value.length != 4) {
                      return 'Enter your current 4-digit PIN.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _pinField(
                  controller: newPinController,
                  label: 'New Transaction PIN',
                  isDark: isDark,
                  obscure: _obscureNew,
                  toggle: () {
                    setState(() => _obscureNew = !_obscureNew);
                  },
                  length: 4,
                  validator: (value) {
                    if (value == null || value.length != 4) {
                      return 'Your new PIN must contain 4 digits.';
                    }
                    if (value == currentPinController.text) {
                      return 'Your new PIN must be different.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _pinField(
                  controller: confirmPinController,
                  label: 'Confirm New Transaction PIN',
                  isDark: isDark,
                  obscure: _obscureConfirm,
                  toggle: () {
                    setState(() => _obscureConfirm = !_obscureConfirm);
                  },
                  length: 4,
                  validator: (value) {
                    if (value == null || value.length != 4) {
                      return 'Confirm your new 4-digit PIN.';
                    }
                    if (value != newPinController.text) {
                      return 'Your new PINs do not match.';
                    }
                    return null;
                  },
                ),

                if (_otpRequested) ...[
                  const SizedBox(height: 20),
                  _otpField(isDark),
                ],

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : (_otpRequested ? _verifyAndChangePin : _requestOtp),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: isDark
                          ? AppColors.surfaceDark
                          : AppColors.divider,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _otpRequested
                                ? 'Verify OTP & Change PIN'
                                : 'Send Verification OTP',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                if (_otpRequested) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => _requestOtp(validateForm: false),
                      child: const Text('Resend OTP'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
