import 'package:flutter/material.dart';

import 'paystack_checkout_screen.dart';
import '../../services/deposit_service.dart';
import '../../services/auth_service.dart';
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

  @override
  void initState() {
    super.initState();
    _loadVerifiedEmail();
  }

  Future<void> _loadVerifiedEmail() async {
    try {
      final user = await AuthService.getMe();

      if (!mounted) return;

      final email = user['email']?.toString().trim() ?? '';
      final isVerified = user['email_verified'] == true;

      if (isVerified &&
          email.isNotEmpty &&
          _emailController.text.trim().isEmpty) {
        setState(() {
          _emailController.text = email;
        });
      }
    } catch (_) {
      // Allow manual email entry if profile loading fails.
    }
  }

  String _safePaymentError(Object error) {
    final message = error.toString().trim().toLowerCase();

    if (message.contains('timeout') || message.contains('timed out')) {
      return 'The request took too long. Please check your internet connection and try again.';
    }

    if (message.contains('socketexception') ||
        message.contains('connection refused') ||
        message.contains('failed host lookup') ||
        message.contains('network is unreachable')) {
      return 'Unable to connect to HYELL. Please check your internet connection and try again.';
    }

    if (message.contains('insufficient balance')) {
      return 'Your payment could not be completed. Please try again later.';
    }

    if (message.contains('already been processed') ||
        message.contains('already processed')) {
      return 'This payment has already been processed. Please check your wallet balance.';
    }

    return 'We could not process your request right now. Please try again. If the problem continues, contact HYELL support.';
  }

  static const Color _green = Color(0xFF00C853);

  final List<int> _quickAmounts = [100, 500, 1000, 2000];

  bool _isProcessing = false;
  bool _paymentInitialized = false;

  String? _reference;
  String? _message;

  int? get _amountInKobo {
    final input = _amountController.text.trim();

    if (input.isEmpty) return null;

    final amount = double.tryParse(input);

    if (amount == null || !amount.isFinite || amount < 100) {
      return null;
    }

    if (input.contains('.') && input.split('.').last.length > 2) {
      return null;
    }

    return (amount * 100).round();
  }

  /// Estimates local Nigerian Paystack pricing.
  ///
  /// 1.5% transaction fee.
  /// ₦100 flat fee for transactions of ₦2,500 and above.
  /// ₦2,000 maximum fee.
  ///
  /// This is only a preview. The actual checkout amount remains
  /// the wallet deposit amount until fee-passing settings are confirmed.
  int? get _estimatedFeeInKobo {
    final depositKobo = _amountInKobo;

    if (depositKobo == null) return null;

    final flatFeeKobo = depositKobo >= 250000 ? 10000 : 0;

    final baseKobo = depositKobo + flatFeeKobo;

    // Gross-up formula for a 1.5% fee, with a ₦0.01 adjustment.
    final estimatedGross = (baseKobo * 10000 / 9850 + 1).ceil();

    final estimatedFee = estimatedGross - depositKobo;

    return estimatedFee > 200000 ? 200000 : estimatedFee;
  }

  int? get _estimatedTotalInKobo {
    final amount = _amountInKobo;
    final fee = _estimatedFeeInKobo;

    if (amount == null || fee == null) return null;

    return amount + fee;
  }

  String _formatNaira(int kobo) {
    final naira = (kobo / 100).toStringAsFixed(2);
    final parts = naira.split('.');
    final whole = parts[0];

    final formattedWhole = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

    return '₦$formattedWhole.${parts[1]}';
  }

  void _selectAmount(int amount) {
    setState(() {
      _amountController.text = amount.toString();
      _message = null;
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

      final isPaystackHost =
          paymentUri != null && paymentUri.host == 'checkout.paystack.com';

      if (paymentUri == null ||
          paymentUri.scheme != 'https' ||
          !isPaystackHost) {
        throw Exception('Invalid Paystack checkout address.');
      }

      if (!mounted) return;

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
        _message = _safePaymentError(e);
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

  Widget _buildFeePreview(bool isDark) {
    final deposit = _amountInKobo;
    final fee = _estimatedFeeInKobo;
    final total = _estimatedTotalInKobo;

    if (deposit == null || fee == null || total == null) {
      return const SizedBox.shrink();
    }

    final secondaryColor = isDark ? Colors.white60 : Colors.black54;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18231D) : const Color(0xFFEFF9F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _green.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Wallet deposit', style: TextStyle(color: secondaryColor)),
              Text(
                _formatNaira(deposit),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Estimated Paystack fee',
                style: TextStyle(color: secondaryColor),
              ),
              Text(
                _formatNaira(fee),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Estimated total',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Text(
                _formatNaira(total),
                style: const TextStyle(
                  color: _green,
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Fee preview only. Your actual checkout amount '
            'is currently your deposit amount. Final fees may '
            'vary depending on the payment method.',
            style: TextStyle(fontSize: 11, height: 1.5, color: secondaryColor),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark ? Colors.white : Colors.black87;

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
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'Enter an amount and pay securely with Paystack.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'Amount (NGN)',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _amountController,
                        enabled: !_paymentInitialized && !_isProcessing,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) {
                          setState(() {
                            _message = null;
                          });
                        },
                        style: TextStyle(color: textColor),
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

                          if (amount < 100) {
                            return 'Minimum deposit amount is ₦100.';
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
                      const SizedBox(height: 16),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        child: _buildFeePreview(isDark),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Email address',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _emailController,
                        enabled: !_paymentInitialized && !_isProcessing,
                        keyboardType: TextInputType.emailAddress,
                        style: TextStyle(color: textColor),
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
                            style: TextStyle(fontSize: 13, color: textColor),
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
                          'Secure payments powered by Paystack',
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
