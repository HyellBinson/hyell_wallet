import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class TransactionPinSetupScreen extends StatefulWidget {
  final String phone;

  const TransactionPinSetupScreen({super.key, required this.phone});

  @override
  State<TransactionPinSetupScreen> createState() =>
      _TransactionPinSetupScreenState();
}

class _TransactionPinSetupScreenState extends State<TransactionPinSetupScreen> {
  final _loginPin = TextEditingController();
  final _otp = TextEditingController();
  final _pin = TextEditingController();
  final _confirmPin = TextEditingController();

  bool _otpSent = false;
  bool _loading = false;
  bool _hideLoginPin = true;
  bool _hidePin = true;
  bool _hideConfirmPin = true;
  String? _error;

  @override
  void dispose() {
    _loginPin.dispose();
    _otp.dispose();
    _pin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!RegExp(r'^\d{6}$').hasMatch(_loginPin.text.trim())) {
      setState(() => _error = 'Enter your 6-digit login PIN.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AuthService.requestTransactionPinOtp(
        phone: widget.phone,
        loginPin: _loginPin.text.trim(),
      );

      if (!mounted) return;
      setState(() => _otpSent = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createPin() async {
    final otp = _otp.text.trim();
    final pin = _pin.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() => _error = 'Enter the complete 6-digit OTP.');
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      setState(() => _error = 'Your transaction PIN must be 4 digits.');
      return;
    }

    if (_confirmPin.text.trim() != pin) {
      setState(() => _error = 'Your PINs do not match.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AuthService.verifyTransactionPinSetup(
        otp: otp,
        transactionPin: pin,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required int length,
    required bool obscure,
    required VoidCallback toggle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: TextInputType.number,
        maxLength: length,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          suffixIcon: IconButton(
            onPressed: toggle,
            icon: Icon(
              obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Set up transaction PIN')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),
              Icon(Icons.lock_outline_rounded, size: 58, color: colors.primary),
              const SizedBox(height: 18),
              const Text(
                'Secure your transactions',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Create a 4-digit PIN to authorize your HYELL purchases.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 30),

              if (!_otpSent) ...[
                Text(
                  'Account phone: ${widget.phone}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 18),
                _field(
                  label: 'Your 6-digit login PIN',
                  controller: _loginPin,
                  length: 6,
                  obscure: _hideLoginPin,
                  toggle: () => setState(() => _hideLoginPin = !_hideLoginPin),
                ),
              ] else ...[
                const Text(
                  'Enter the OTP sent to your registered phone, then create your transaction PIN.',
                ),
                const SizedBox(height: 18),
                _field(
                  label: '6-digit OTP',
                  controller: _otp,
                  length: 6,
                  obscure: false,
                  toggle: () {},
                ),
                _field(
                  label: 'New 4-digit transaction PIN',
                  controller: _pin,
                  length: 4,
                  obscure: _hidePin,
                  toggle: () => setState(() => _hidePin = !_hidePin),
                ),
                _field(
                  label: 'Confirm transaction PIN',
                  controller: _confirmPin,
                  length: 4,
                  obscure: _hideConfirmPin,
                  toggle: () =>
                      setState(() => _hideConfirmPin = !_hideConfirmPin),
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 4),
                Text(_error!, style: TextStyle(color: colors.error)),
              ],

              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _loading
                      ? null
                      : (_otpSent ? _createPin : _sendOtp),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_otpSent ? 'Create transaction PIN' : 'Send OTP'),
                ),
              ),
              if (_otpSent)
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                          _otpSent = false;
                          _error = null;
                        }),
                  child: const Text('Back'),
                ),
              const SizedBox(height: 12),
              Text(
                'For development testing, the OTP appears in your backend terminal.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
