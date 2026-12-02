import 'package:flutter/material.dart';
import 'paystack_checkout_screen.dart';

import '../../services/deposit_service.dart';
import '../../widgets/hyell_loader.dart';

class AddMoneyScreen extends StatefulWidget {
  const AddMoneyScreen({super.key});

  @override
  State<AddMoneyScreen> createState() => _AddMoneyScreenState();
}

class _AddMoneyScreenState extends State<AddMoneyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _emailController = TextEditingController();

  static const Color _green = Color(0xFF00C853);

  final List<int> _quickAmounts = [500, 1000, 2000, 5000];

  bool _isProcessing = false;
  bool _paymentInitialized = false;

  String? _reference;
  String? _message;

  @override
  void dispose() {
    _amountController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _selectAmount(int amount) {
    setState(() {
      _amountController.text = amount.toString();
    });
  }

  Future<void> _startPayment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isProcessing = true;
      _message = null;
    });

    try {
      final result = await DepositService.initialize(
        amount: _amountController.text.trim(),
        email: _emailController.text.trim(),
      );

      final reference = result['reference'];
      final authorizationUrl = result['authorization_url'];

      if (reference is! String || authorizationUrl is! String) {
        throw Exception('Invalid payment response from HYELL.');
      }

      final paymentUri = Uri.tryParse(authorizationUrl);

      final isSquadHost =
          paymentUri != null &&
          (paymentUri.host == 'sandbox-pay.squadco.com' ||
              paymentUri.host == 'pay.squadco.com');

      if (paymentUri == null || paymentUri.scheme != 'https' || !isSquadHost) {
        throw Exception('Invalid Squad checkout address.');
      }

      if (!mounted) return;

      // Save the reference before opening checkout.
      // This allows the user to verify even if they close checkout.
      setState(() {
        _reference = reference;
        _paymentInitialized = true;
        _message =
            'Complete your payment in the checkout window. '
            'Return here afterwards to verify your payment.';
      });

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaystackCheckoutScreen(checkoutUri: paymentUri),
        ),
      );

      if (!mounted) return;

      setState(() {
        _message =
            'Have you completed the payment? '
            'Tap the button below to check its status.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _message = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _verifyPayment() async {
    final reference = _reference;

    if (reference == null) return;

    setState(() {
      _isProcessing = true;
      _message = 'Checking your payment...';
    });

    try {
      final result = await DepositService.verify(reference: reference);

      if (!mounted) return;

      final paymentStatus = result['status']?.toString();

      if (paymentStatus == 'completed') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wallet funded successfully!'),
            backgroundColor: _green,
          ),
        );

        Navigator.of(context).pop(true);
        return;
      }

      setState(() {
        _message =
            result['message']?.toString() ??
            'Payment has not been confirmed yet. Please try again.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _message = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D0F0E)
          : const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: const Text('Add money'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
  child: _isProcessing
      ? Center(
          child: HyellLoader(
            size: 90,
            showLabel: true,
            label: _paymentInitialized
                ? 'Verifying your payment...'
                : 'Initializing secure payment...',
            color: _green,
          ),
        )
      : SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),

                const Center(
                  child: CircleAvatar(
                    radius: 35,
                    backgroundColor: Color(0x1A00C853),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: _green,
                      size: 35,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Center(
                  child: Text(
                    'Fund your HYELL wallet',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Center(
                  child: Text(
                    'Enter an amount and pay securely with Squad.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                const Text(
                  'Amount (NGN)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 10),

                TextFormField(
                  controller: _amountController,
                  enabled: !_paymentInitialized && !_isProcessing,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    prefixText: '₦ ',
                    hintText: 'Enter amount',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    final input = value?.trim() ?? '';
                    final amount = double.tryParse(input);

                    if (amount == null || !amount.isFinite) {
                      return 'Enter a valid amount.';
                    }

                    if (amount < 500) {
                      return 'Minimum deposit amount is ₦500.';
                    }

                    if (amount > 99999999.99) {
                      return 'Amount is too large.';
                    }

                    if (input.contains('.') &&
                        input.split('.').last.length > 2) {
                      return 'Maximum of 2 decimal places allowed.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _quickAmounts.map((amount) {
                    return ActionChip(
                      label: Text('₦$amount'),
                      onPressed: _paymentInitialized || _isProcessing
                          ? null
                          : () => _selectAmount(amount),
                      backgroundColor: const Color(0x1A00C853),
                      labelStyle: const TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 28),

                const Text(
                  'Email address',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 10),

                TextFormField(
                  controller: _emailController,
                  enabled: !_paymentInitialized && !_isProcessing,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'Enter your email address',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';

                    if (email.isEmpty ||
                        !RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(email)) {
                      return 'Enter a valid email address.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 28),

                if (_message != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1D2922)
                          : const Color(0xFFE9F8EF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _message!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

               SizedBox(
  width: double.infinity,
  height: 54,
  child: ElevatedButton(
    onPressed: _isProcessing
        ? null
        : _paymentInitialized
            ? _verifyPayment
            : _startPayment,
    style: ElevatedButton.styleFrom(
      backgroundColor: _green,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    child: Text(
      _paymentInitialized
          ? 'I have paid — verify payment'
          : 'Continue to payment',
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 15,
      ),
    ),
  ),
),
                if (_paymentInitialized) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: _isProcessing
                          ? null
                          : () {
                              setState(() {
                                _paymentInitialized = false;
                                _reference = null;
                                _message = null;
                              });
                            },
                      child: const Text('Start a new deposit'),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                const Center(
                  child: Text(
                    'Secure payments powered by Squad',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
