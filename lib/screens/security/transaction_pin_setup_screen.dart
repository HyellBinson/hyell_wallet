import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class TransactionPinSetupScreen extends StatefulWidget {
  // Kept optional so existing navigation calls passing phone still compile.
  const TransactionPinSetupScreen({super.key, this.phone});

  final String? phone;

  @override
  State<TransactionPinSetupScreen> createState() =>
      _TransactionPinSetupScreenState();
}

class _TransactionPinSetupScreenState extends State<TransactionPinSetupScreen> {
  final _loginPin = TextEditingController();
  final _pin = TextEditingController();
  final _confirmPin = TextEditingController();

  bool _loading = false;
  bool _hideLoginPin = true;
  bool _hidePin = true;
  bool _hideConfirmPin = true;

  String? _error;

  @override
  void dispose() {
    _loginPin.dispose();
    _pin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  Future<void> _createPin() async {
    if (_loading) return;

    final loginPin = _loginPin.text.trim();
    final pin = _pin.text.trim();
    final confirmPin = _confirmPin.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(loginPin)) {
      setState(() => _error = 'Enter your 6-digit login PIN.');
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      setState(() => _error = 'Your transaction PIN must contain 4 digits.');
      return;
    }

    if (confirmPin != pin) {
      setState(() => _error = 'Your transaction PINs do not match.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AuthService.setupTransactionPin(
        loginPin: loginPin,
        transactionPin: pin,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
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
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: TextInputType.number,
        maxLength: length,
        enabled: !_loading,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          prefixIcon: const Icon(Icons.lock_outline_rounded),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          suffixIcon: IconButton(
            onPressed: _loading ? null : toggle,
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
              const SizedBox(height: 22),

              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.shield_outlined,
                    size: 40,
                    color: colors.primary,
                  ),
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Secure your transactions',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),

              const SizedBox(height: 9),

              Text(
                'Create a 4-digit PIN to authorize your HYELL purchases.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: colors.onSurfaceVariant),
              ),

              const SizedBox(height: 32),

              _field(
                label: 'Your 6-digit login PIN',
                controller: _loginPin,
                length: 6,
                obscure: _hideLoginPin,
                toggle: () {
                  setState(() => _hideLoginPin = !_hideLoginPin);
                },
              ),

              _field(
                label: 'New 4-digit transaction PIN',
                controller: _pin,
                length: 4,
                obscure: _hidePin,
                toggle: () {
                  setState(() => _hidePin = !_hidePin);
                },
              ),

              _field(
                label: 'Confirm transaction PIN',
                controller: _confirmPin,
                length: 4,
                obscure: _hideConfirmPin,
                toggle: () {
                  setState(() => _hideConfirmPin = !_hideConfirmPin);
                },
              ),

              if (_error != null) ...[
                const SizedBox(height: 2),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],

              const SizedBox(height: 18),

              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: _loading ? null : _createPin,
                  child: _loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Create transaction PIN',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 18),

              Text(
                'Your login PIN is used to verify your identity. '
                'Your transaction PIN will be used to authorize purchases.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
