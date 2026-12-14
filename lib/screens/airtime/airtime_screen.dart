import 'package:flutter/material.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'airtime_history_screen.dart';
import '../../widgets/enter_pin_sheet.dart';

import 'airtime_service.dart';
import '../../services/auth_service.dart';
import '../security/transaction_pin_setup_screen.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../home/widgets/marketing_campaign_banner.dart';
import '../../widgets/hyell_loader.dart';
import '../../services/transaction_service.dart';
import '../../screens/transaction/transaction_result_screen.dart';

String? detectNigerianAirtimeNetwork(String number) {
  if (number.length != 11 || !RegExp(r'^0[0-9]{10}$').hasMatch(number)) {
    return null;
  }

  if (number.startsWith('07025') || number.startsWith('07026')) {
    return 'MTN';
  }

  if (number.startsWith('0702')) {
    return null;
  }

  const networkPrefixes = {
    'MTN': [
      '0703',
      '0704',
      '0706',
      '0707',
      '0803',
      '0806',
      '0810',
      '0813',
      '0814',
      '0816',
      '0903',
      '0906',
      '0913',
      '0916',
    ],
    'Airtel': [
      '0701',
      '0708',
      '0802',
      '0808',
      '0812',
      '0901',
      '0902',
      '0904',
      '0907',
      '0911',
      '0912',
    ],
    'Glo': ['0705', '0805', '0807', '0811', '0815', '0905', '0915'],
    'T2mobile': ['0809', '0817', '0818', '0908', '0909'],
  };

  final prefix = number.substring(0, 4);

  for (final entry in networkPrefixes.entries) {
    if (entry.value.contains(prefix)) {
      return entry.key;
    }
  }

  return null;
}

String? validateAirtimePhoneNumber(String number, String network) {
  if (number.length != 11) {
    return 'Phone number must contain exactly 11 digits.';
  }

  if (!number.startsWith('0')) {
    return 'Enter a valid Nigerian phone number.';
  }

  final detectedNetwork = detectNigerianAirtimeNetwork(number);

  if (detectedNetwork == null) {
    return 'We could not identify this number’s network.';
  }

  if (detectedNetwork.toLowerCase() != network.toLowerCase()) {
    return 'This number appears to belong to $detectedNetwork, not $network.';
  }

  return null;
}

class AirtimeScreen extends StatefulWidget {
  const AirtimeScreen({super.key});

  @override
  State<AirtimeScreen> createState() => _AirtimeScreenState();
}

class _AirtimeScreenState extends State<AirtimeScreen> {
  String? selectedNetwork;
  String phoneNumber = '';
  String? _idempotencyRequest;
  String? _idempotencyKey;
  int? selectedAmount;
  String? amountError;
  bool _processingDialogVisible = false;
  final TextEditingController _amountController = TextEditingController();
  @override
  void initState() {
    super.initState();
    _loadRecentAirtimePurchases();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  List<WalletTransactionItem> recentAirtimePurchases = [];
  bool isLoadingRecentAirtime = true;

  Future<bool> _ensureTransactionPin() async {
    final hasPin = await AuthService.hasTransactionPin();

    if (hasPin) return true;
    if (!mounted) return false;

    final profile = await AuthService.getMe();

    if (!mounted) return false;

    final phone = profile['phone']?.toString() ?? '';

    if (phone.isEmpty) {
      throw Exception('Could not find your registered phone number.');
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionPinSetupScreen(phone: phone),
      ),
    );

    return result == true;
  }

  void _showProcessingLoader() {
    if (!mounted || _processingDialogVisible) return;

    _processingDialogVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HyellLoader(
                    size: 76,
                    showLabel: true,
                    label: 'Processing your airtime...',
                  ),
                  SizedBox(height: 18),
                  Text(
                    'Please wait while we process your purchase.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _hideProcessingLoader() {
    if (!mounted || !_processingDialogVisible) return;

    _processingDialogVisible = false;

    Navigator.of(context, rootNavigator: true).pop();
  }

  Future<WalletTransactionItem?> _getTransactionByReference(
    String reference,
  ) async {
    for (int attempt = 0; attempt < 4; attempt++) {
      try {
        final transactions = await TransactionService.getTransactions();

        for (final transaction in transactions) {
          if (transaction.reference.trim() == reference.trim()) {
            return transaction;
          }
        }
      } catch (e) {
        debugPrint('HYELL airtime transaction lookup error: $e');
      }

      if (attempt < 3) {
        await Future.delayed(const Duration(milliseconds: 700));
      }
    }

    return null;
  }

  Future<void> _loadRecentAirtimePurchases() async {
    try {
      final transactions = await TransactionService.getTransactions();

      final airtimeTransactions = transactions.where((transaction) {
        final status = transaction.status.toLowerCase().trim();
        final type = transaction.type.toLowerCase().trim();
        final description = transaction.description.toLowerCase().trim();

        final isSuccessful = [
          'success',
          'successful',
          'completed',
        ].contains(status);

        final isAirtime =
            type.contains('airtime') ||
            description.contains('airtime') ||
            description.contains('recharge') ||
            description.contains('top up') ||
            description.contains('topup');

        return isSuccessful && isAirtime;
      }).toList();

      airtimeTransactions.sort((a, b) {
        final dateA = a.createdAt;
        final dateB = b.createdAt;

        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;

        return dateB.compareTo(dateA);
      });

      if (!mounted) return;

      setState(() {
        recentAirtimePurchases = airtimeTransactions.take(3).toList();
        isLoadingRecentAirtime = false;
      });
    } catch (e) {
      debugPrint('HYELL recent airtime error: $e');

      if (!mounted) return;

      setState(() {
        isLoadingRecentAirtime = false;
      });
    }
  }

  String? _getTransactionNetwork(WalletTransactionItem transaction) {
    final details =
        '${transaction.provider ?? ''} '
        '${transaction.description}';

    final value = details.toLowerCase();

    if (value.contains('mtn')) return 'MTN';
    if (value.contains('airtel')) return 'Airtel';
    if (value.contains('glo')) return 'Glo';

    if (value.contains('t2mobile') ||
        value.contains('t2 mobile') ||
        value.contains('9mobile')) {
      return 'T2mobile';
    }

    // Try identifying the network from the recipient number.
    final recipient = transaction.recipient?.trim() ?? '';

    return detectNigerianAirtimeNetwork(recipient);
  }

  Future<void> _repeatAirtimePurchase(WalletTransactionItem transaction) async {
    final network = _getTransactionNetwork(transaction);
    final phone = transaction.recipient?.trim() ?? '';

    if (network == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'We could not retrieve the network or phone number for this purchase.',
          ),
        ),
      );
      return;
    }

    final amount = transaction.amount.round();

    if (amount < 50 || amount > 50000) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hyell_last_airtime_phone', phone);

    if (!mounted) return;

    setState(() {
      selectedNetwork = network;
      phoneNumber = phone;
      selectedAmount = amount;
      _amountController.text = amount.toString();
      amountError = null;
    });
  }

  Future<void> _openAirtimeTransactionResult(String reference) async {
    final transaction = await _getTransactionByReference(reference);

    if (!mounted) return;

    // Close the processing loader before opening the result screen.
    _hideProcessingLoader();

    if (transaction == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your airtime request was submitted, but its transaction '
            'details are not available yet. Please check your history.',
          ),
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionResultScreen(transaction: transaction),
      ),
    );
  }

  Future<void> _purchaseAirtime({
    required String network,
    required String phone,
    required int amount,
  }) async {
    final phoneError = validateAirtimePhoneNumber(phone, network);

    if (phoneError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(phoneError)));
      return;
    }

    try {
      // Ensure transaction PIN is configured.
      final pinSetupCompleted = await _ensureTransactionPin();

      if (!pinSetupCompleted || !mounted) return;

      // Request transaction PIN.
      final transactionPin = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const EnterPinSheet(),
      );

      if (!mounted || transactionPin == null) return;

      // Generate or reuse idempotency key.
      final requestIdentity = '$network|$phone|$amount';

      if (_idempotencyRequest != requestIdentity || _idempotencyKey == null) {
        _idempotencyRequest = requestIdentity;
        _idempotencyKey = AirtimeService.newIdempotencyKey();
      }

      // Show HYELL logo loader before submitting the purchase.
      _showProcessingLoader();

      // Submit airtime purchase.
      final result = await AirtimeService.purchase(
        network: network,
        amount: amount,
        phoneNumber: phone,
        transactionPin: transactionPin,
        idempotencyKey: _idempotencyKey!,
      );

      if (!mounted) return;

      final status = result.status.toLowerCase().trim();

      // Successful purchase.
      if (status == 'success' ||
          status == 'completed' ||
          status == 'successful') {
        _idempotencyKey = null;
        _idempotencyRequest = null;
      }
      // Failed purchase.
      else if (status == 'failed' || status == 'failure') {
        _idempotencyKey = null;
        _idempotencyRequest = null;
      }

      // Pending and unknown statuses retain the same idempotency key.
      // The transaction history will provide the authoritative status.

      // Fetch transaction and display the appropriate result screen.
      await _openAirtimeTransactionResult(result.reference);
    } catch (e) {
      if (!mounted) return;

      // Close the loader if it is still visible.
      _hideProcessingLoader();

      // Preserve the idempotency key after connection errors/timeouts.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _showAirtimePurchaseSheet(BuildContext context, int amount) {
    final network = selectedNetwork!;
    final phone = phoneNumber.trim();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _AirtimePurchaseSheet(
          network: network,
          phoneNumber: phone,
          amount: amount,
          onPurchase: () =>
              _purchaseAirtime(network: network, phone: phone, amount: amount),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ========================================================
            // FIXED HEADER - DOES NOT SCROLL
            // ========================================================
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Airtime',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AirtimeHistoryScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'History',
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ========================================================
            // SCROLLABLE CONTENT
            // ========================================================
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ======================================================
                    // BANNER
                    // ======================================================
                    const AirtimeScreenCampaignBanner(),

                    const SizedBox(height: 22),

                    // ======================================================
                    // SELECT NETWORK
                    // ======================================================
                    Text(
                      'Select Network',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: _NetworkTile(
                            name: 'MTN',
                            isSelected: selectedNetwork == 'MTN',
                            onTap: () {
                              setState(() {
                                selectedNetwork = 'MTN';
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _NetworkTile(
                            name: 'Airtel',
                            isSelected: selectedNetwork == 'Airtel',
                            onTap: () {
                              setState(() {
                                selectedNetwork = 'Airtel';
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _NetworkTile(
                            name: 'Glo',
                            isSelected: selectedNetwork == 'Glo',
                            onTap: () {
                              setState(() {
                                selectedNetwork = 'Glo';
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _NetworkTile(
                            name: 'T2mobile',
                            isSelected: selectedNetwork == 'T2mobile',
                            onTap: () {
                              setState(() {
                                selectedNetwork = 'T2mobile';
                              });
                            },
                          ),
                        ),
                      ],
                    ),

                    // ===================================================
                    // RECENT AIRTIME + QUICK AIRTIME
                    // ===================================================
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      reverseDuration: const Duration(milliseconds: 250),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: selectedNetwork == null
                          ? Padding(
                              key: const ValueKey('airtime-home-highlights'),
                              padding: const EdgeInsets.only(top: 22),
                              child: _AirtimeHomeHighlights(
                                recentPurchases: recentAirtimePurchases,
                                isLoadingRecent: isLoadingRecentAirtime,
                                getNetwork: _getTransactionNetwork,
                                onRecentTap: _repeatAirtimePurchase,
                                onQuickAmountTap: (amount) {
                                  setState(() {
                                    selectedAmount = amount;
                                    _amountController.text = amount.toString();
                                    amountError = null;
                                  });
                                },
                                selectedAmount: selectedAmount,
                              ),
                            )
                          : const SizedBox(
                              key: ValueKey('airtime-home-hidden'),
                            ),
                    ),

                    // ===================================================
                    // PHONE NUMBER
                    // ===================================================
                    if (selectedNetwork != null) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Phone number',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      _PhoneNumberField(
                        network: selectedNetwork!,
                        initialPhoneNumber: phoneNumber,
                        onChanged: (value) {
                          setState(() {
                            phoneNumber = value;
                          });
                        },
                      ),
                    ],

                    // =================================================
                    // AIRTIME AMOUNT
                    // =================================================
                    if (selectedNetwork != null) ...[
                      const SizedBox(height: 22),
                      _AirtimeAmountSection(
                        selectedAmount: selectedAmount,
                        amountController: _amountController,
                        onAmountSelected: (amount) {
                          setState(() {
                            selectedAmount = amount;
                          });
                        },
                        onAmountError: (error) {
                          setState(() {
                            amountError = error;
                          });
                        },
                      ),
                    ],

                    // =================================================
                    // BUY AIRTIME BUTTON
                    // =================================================
                    if (selectedNetwork != null &&
                        phoneNumber.trim().isNotEmpty) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed:
                              selectedAmount != null &&
                                  selectedAmount! >= 50 &&
                                  selectedAmount! <= 50000 &&
                                  validateAirtimePhoneNumber(
                                        phoneNumber.trim(),
                                        selectedNetwork!,
                                      ) ==
                                      null
                              ? () => _showAirtimePurchaseSheet(
                                  context,
                                  selectedAmount!,
                                )
                              : null,
                          child: const Text(
                            'Buy Airtime',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AirtimeHomeHighlights extends StatelessWidget {
  final List<WalletTransactionItem> recentPurchases;
  final bool isLoadingRecent;
  final String? Function(WalletTransactionItem) getNetwork;
  final ValueChanged<WalletTransactionItem> onRecentTap;
  final ValueChanged<int> onQuickAmountTap;
  final int? selectedAmount;

  const _AirtimeHomeHighlights({
    required this.recentPurchases,
    required this.isLoadingRecent,
    required this.getNetwork,
    required this.onRecentTap,
    required this.onQuickAmountTap,
    required this.selectedAmount,
  });

  static const Color _tile = Color(0xFF12543D);
  static const Color _green = Color(0xFF00C853);
  static const Color _brightGreen = Color(0xFF65FFA5);
  static const Color _mutedGreen = Color(0xFFB9DCCB);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Compact layout for narrow phones.
        final compact = constraints.maxWidth < 360;

        final cardHeight = compact ? 240.0 : 250.0;
        final cardPadding = compact ? 9.0 : 12.0;
        final iconPadding = compact ? 7.0 : 9.0;
        final spacing = compact ? 7.0 : 10.0;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // RECENT AIRTIME
            Expanded(
              child: _AnimatedHighlightCard(
                delay: 0,
                child: Container(
                  height: cardHeight,
                  padding: EdgeInsets.all(cardPadding),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0B5037),
                        Color(0xFF073D2B),
                        Color(0xFF052C20),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _brightGreen.withValues(alpha: 0.28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _green.withValues(alpha: 0.17),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(iconPadding),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00E676), Color(0xFF00A844)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.history_rounded,
                              color: Colors.white,
                              size: compact ? 16 : 19,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Expanded(
                            child: Text(
                              'Recent',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: spacing),
                      const Text(
                        'Recharge again',
                        style: TextStyle(color: _mutedGreen, fontSize: 10),
                      ),
                      SizedBox(height: spacing),

                      Expanded(
                        child: isLoadingRecent
                            ? const Center(
                                child: HyellLoader(size: 36, showLabel: false),
                              )
                            : recentPurchases.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.phone_android_rounded,
                                      color: _brightGreen.withValues(
                                        alpha: 0.8,
                                      ),
                                      size: 27,
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'No recent recharges',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: _mutedGreen,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                children: recentPurchases.take(2).map((
                                  transaction,
                                ) {
                                  final network = getNetwork(transaction);
                                  final phone =
                                      transaction.recipient?.trim() ?? '';

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: ExpandedRecentAirtimeRow(
                                      network: network ?? 'Airtime',
                                      phone: phone,
                                      amount: transaction.formattedAmount,
                                      onTap: () => onRecentTap(transaction),
                                    ),
                                  );
                                }).toList(),
                              ),
                      ),

                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.touch_app_rounded,
                            color: _brightGreen,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          const Expanded(
                            child: Text(
                              'Tap to reuse',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _brightGreen,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: _brightGreen.withValues(alpha: 0.8),
                            size: 13,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            // QUICK AIRTIME / HYELL OFFERS
            Expanded(
              child: _AnimatedHighlightCard(
                delay: 150,
                child: Container(
                  height: cardHeight,
                  padding: EdgeInsets.all(cardPadding),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0B5037),
                        Color(0xFF073D2B),
                        Color(0xFF052C20),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _brightGreen.withValues(alpha: 0.28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _green.withValues(alpha: 0.17),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(iconPadding),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00E676), Color(0xFF00A844)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.bolt_rounded,
                              color: Colors.white,
                              size: compact ? 16 : 19,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Expanded(
                            child: Text(
                              'Quick Airtime',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: spacing),
                      const Text(
                        'Pick an amount',
                        style: TextStyle(color: _mutedGreen, fontSize: 10),
                      ),
                      SizedBox(height: compact ? 7 : 17),

                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            const amounts = [100, 200, 500, 1000];
                            const gap = 7.0;
                            final itemWidth = (box.maxWidth - gap) / 2;

                            return Wrap(
                              spacing: gap,
                              runSpacing: compact ? 5 : 10,
                              children: amounts.map((amount) {
                                final isSelected = selectedAmount == amount;

                                return SizedBox(
                                  width: itemWidth,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    decoration: BoxDecoration(
                                      gradient: isSelected
                                          ? const LinearGradient(
                                              colors: [
                                                Color(0xFF00E676),
                                                Color(0xFF00B84A),
                                              ],
                                            )
                                          : null,
                                      color: isSelected ? null : _tile,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected
                                            ? _brightGreen
                                            : _brightGreen.withValues(
                                                alpha: 0.20,
                                              ),
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: _green.withValues(
                                                  alpha: 0.30,
                                                ),
                                                blurRadius: 10,
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () => onQuickAmountTap(amount),
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: compact ? 7 : 12,
                                            horizontal: 2,
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  '₦$amount',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w900,
                                                    color: isSelected
                                                        ? const Color(
                                                            0xFF073D2B,
                                                          )
                                                        : Colors.white,
                                                  ),
                                                ),
                                                if (isSelected)
                                                  const Padding(
                                                    padding: EdgeInsets.only(
                                                      left: 3,
                                                    ),
                                                    child: Icon(
                                                      Icons
                                                          .check_circle_rounded,
                                                      color: Color(0xFF073D2B),
                                                      size: 12,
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
                              }).toList(),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.flash_on_rounded,
                            color: _brightGreen,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          const Expanded(
                            child: Text(
                              'Choose your amount',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _brightGreen,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class ExpandedRecentAirtimeRow extends StatelessWidget {
  final String network;
  final String phone;
  final String amount;
  final VoidCallback onTap;

  const ExpandedRecentAirtimeRow({
    super.key,
    required this.network,
    required this.phone,
    required this.amount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF12543D),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 43,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF65FFA5).withValues(alpha: 0.10),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.phone_android_rounded,
                color: Color(0xFF65FFA5),
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      network,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      phone.isEmpty ? 'Phone unavailable' : phone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFB9DCCB),
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF65FFA5),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedHighlightCard extends StatelessWidget {
  final Widget child;
  final int delay;

  const _AnimatedHighlightCard({required this.child, required this.delay});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 750 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, animatedChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 25 * (1 - value)),
            child: Transform.scale(
              scale: 0.94 + (0.06 * value),
              child: animatedChild,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _AirtimeAmountSection extends StatelessWidget {
  final int? selectedAmount;
  final ValueChanged<int> onAmountSelected;
  final TextEditingController amountController;
  final ValueChanged<String?> onAmountError;

  const _AirtimeAmountSection({
    required this.selectedAmount,
    required this.onAmountSelected,
    required this.amountController,
    required this.onAmountError,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final amounts = [100, 200, 500, 1000, 2000, 5000];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============================================================
          // TITLE
          // ============================================================
          Row(
            children: [
              Expanded(
                child: Text(
                  'Airtime Amount',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),

              Icon(Icons.phone_in_talk_rounded, color: colors.primary),
            ],
          ),

          const SizedBox(height: 16),

          // ============================================================
          // QUICK AMOUNTS
          // ============================================================
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width < 320 ? 2 : 3;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: amounts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.45,
                ),
                itemBuilder: (context, index) {
                  final amount = amounts[index];

                  return _AirtimeAmountCard(
                    amount: amount,
                    isSelected: selectedAmount == amount,
                    onTap: () {
                      amountController.text = amount.toString();

                      onAmountSelected(amount);
                    },
                  );
                },
              );
            },
          ),

          const SizedBox(height: 18),

          // ============================================================
          // CUSTOM AMOUNT
          // ============================================================
          Text(
            'Enter amount',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: colors.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onChanged: (value) {
              final amount = int.tryParse(value);

              if (amount == null || amount == 0) {
                onAmountSelected(0);
                onAmountError(null);
                return;
              }

              if (amount < 50) {
                onAmountSelected(0);
                onAmountError('Minimum airtime amount is ₦50');
                return;
              }

              if (amount > 50000) {
                onAmountSelected(0);
                onAmountError('Maximum airtime amount is ₦50,000');
                return;
              }

              onAmountSelected(amount);
              onAmountError(null);
            },
            decoration: InputDecoration(
              hintText: 'Enter amount',
              prefixText: '₦ ',
              prefixStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.primary, width: 1.5),
              ),
            ),
          ),

          const SizedBox(height: 7),

          Text(
            'Minimum ₦50 • Maximum ₦50,000',
            style: TextStyle(
              fontSize: 11,
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _AirtimeAmountCard extends StatelessWidget {
  final int amount;
  final bool isSelected;
  final VoidCallback onTap;

  const _AirtimeAmountCard({
    required this.amount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? colors.primary : colors.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '₦${amount.toString()}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Airtime',
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),

              if (isSelected) ...[
                const SizedBox(height: 5),

                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: AppColors.success,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NetworkTile extends StatelessWidget {
  final String name;
  final bool isSelected;
  final VoidCallback onTap;

  const _NetworkTile({
    required this.name,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary.withValues(alpha: 0.10)
              : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.success : colors.outlineVariant,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? AppColors.success : colors.onSurface,
                ),
              ),
            ),

            if (isSelected) ...[
              const SizedBox(width: 2),

              Icon(Icons.check_rounded, size: 14, color: AppColors.primaryDark),
            ],
          ],
        ),
      ),
    );
  }
}

class _PhoneNumberField extends StatefulWidget {
  final String network;
  final ValueChanged<String> onChanged;
  final String initialPhoneNumber;

  const _PhoneNumberField({
    super.key,
    required this.network,
    required this.onChanged,
    this.initialPhoneNumber = '',
  });

  @override
  State<_PhoneNumberField> createState() => _PhoneNumberFieldState();
}

class _PhoneNumberFieldState extends State<_PhoneNumberField> {
  static const String _savedPhoneKey = 'hyell_last_airtime_phone';

  final TextEditingController _phoneController = TextEditingController();
  @override
  void initState() {
    super.initState();

    _phoneController.text = widget.initialPhoneNumber;
    _restoreLastNumber();
  }

  Future<void> _restoreLastNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNumber = prefs.getString(_savedPhoneKey);

    if (!mounted || savedNumber == null || _phoneController.text.isNotEmpty) {
      return;
    }

    _phoneController.text = savedNumber;
    widget.onChanged(savedNumber);
  }

  String _normalizePhoneNumber(String value) {
    String digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.startsWith('234') && digits.length == 13) {
      digits = '0${digits.substring(3)}';
    } else if (digits.length == 10) {
      digits = '0$digits';
    }

    return digits;
  }

  void _handlePhoneChange(String value) {
    widget.onChanged(value);

    if (value.length == 11) {
      SharedPreferences.getInstance().then((prefs) {
        prefs.setString(_savedPhoneKey, value);
      });
    }
  }

  Future<void> _pickContact() async {
    final permission = await FlutterContacts.permissions.request(
      PermissionType.read,
    );

    if (permission != PermissionStatus.granted) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contact permission is required to select a contact.'),
        ),
      );
      return;
    }

    final contact = await FlutterContacts.native.showPicker(
      properties: {ContactProperty.phone},
    );

    if (!mounted || contact == null || contact.phones.isEmpty) {
      return;
    }

    final number = _normalizePhoneNumber(contact.phones.first.number);

    _phoneController.text = number;
    _handlePhoneChange(number);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final number = _phoneController.text.trim();

    final error = number.isEmpty
        ? null
        : validateAirtimePhoneNumber(number, widget.network);

    return TextField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      maxLength: 11,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(11),
      ],
      onChanged: _handlePhoneChange,
      decoration: InputDecoration(
        hintText: 'Enter phone number',
        counterText: '',
        errorText: error,

        prefixIcon: Padding(
          padding: const EdgeInsets.all(10),
          child: _NetworkLogo(network: widget.network),
        ),

        suffixIcon: IconButton(
          onPressed: _pickContact,
          icon: Icon(Icons.contacts_outlined, color: colors.primary),
        ),

        filled: true,
        fillColor: colors.surface,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
    );
  }
}

class _AmountChip extends StatelessWidget {
  final int amount;
  final VoidCallback onTap;

  const _AmountChip({required this.amount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Text(
          '₦${amount.toString()}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),
      ),
    );
  }
}

class _NetworkLogo extends StatelessWidget {
  final String network;

  const _NetworkLogo({required this.network});

  String get assetPath {
    switch (network) {
      case 'MTN':
        return 'assets/images/networks/mtn.png';

      case 'Airtel':
        return 'assets/images/networks/airtel.png';

      case 'Glo':
        return 'assets/images/networks/glo.png';

      case 'T2mobile':
        return 'assets/images/networks/T2mobile.png';

      default:
        return 'assets/images/networks/T2mobile.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(assetPath, width: 28, height: 28, fit: BoxFit.contain);
  }
}

class _AirtimePurchaseSheet extends StatelessWidget {
  final String network;
  final String phoneNumber;
  final int amount;
  final Future<void> Function() onPurchase;

  const _AirtimePurchaseSheet({
    required this.network,
    required this.phoneNumber,
    required this.amount,
    required this.onPurchase,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'Confirm Purchase',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),

            const SizedBox(height: 20),

            // Network
            Row(
              children: [
                _NetworkLogo(network: network),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    network,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Phone number
            Row(
              children: [
                Icon(Icons.phone_outlined, color: colors.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    phoneNumber,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Amount
            Row(
              children: [
                Icon(Icons.payments_outlined, color: colors.onSurfaceVariant),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Airtime',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  '₦$amount',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Confirm purchase
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await onPurchase();
                },
                child: const Text(
                  'Confirm Purchase',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AirtimePinSheet extends StatefulWidget {
  const _AirtimePinSheet();

  @override
  State<_AirtimePinSheet> createState() => _AirtimePinSheetState();
}

class _AirtimePinSheetState extends State<_AirtimePinSheet> {
  final TextEditingController _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _verifyPin() {
    final pin = _pinController.text;

    if (pin.length != 4) {
      return;
    }

    // Temporary PIN for testing.
    const savedPin = '1234';

    if (pin == savedPin) {
      Navigator.pop(context, true);
    } else {
      _pinController.clear();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Incorrect PIN')));

      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    final pin = _pinController.text;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ============================================================
              // HANDLE
              // ============================================================
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              const SizedBox(height: 22),

              // ============================================================
              // LOCK ICON
              // ============================================================
              Icon(Icons.lock_rounded, size: 30, color: AppColors.primaryDark),

              const SizedBox(height: 10),

              // ============================================================
              // TITLE
              // ============================================================
              const Text(
                'Enter your PIN',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),

              const SizedBox(height: 6),

              Text(
                'Enter your 4-digit transaction PIN',
                style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
              ),

              const SizedBox(height: 22),

              // ============================================================
              // PIN CIRCLES
              // ============================================================
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                transform: Matrix4.translationValues(
                  0,
                  keyboardHeight > 0 ? -8 : 0,
                  0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    final isFilled = index < pin.length;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      curve: Curves.easeOut,
                      margin: const EdgeInsets.symmetric(horizontal: 9),
                      width: isFilled ? 16 : 14,
                      height: isFilled ? 16 : 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled ? colors.primary : Colors.transparent,
                        border: Border.all(
                          color: isFilled ? colors.primary : colors.outline,
                          width: 2,
                        ),
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(height: 18),

              // ============================================================
              // HIDDEN PIN INPUT
              // ============================================================
              SizedBox(
                height: 1,
                width: 1,
                child: TextField(
                  controller: _pinController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  showCursor: false,
                  style: const TextStyle(
                    color: Colors.transparent,
                    fontSize: 1,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                  ),
                  onChanged: (value) {
                    setState(() {});

                    if (value.length == 4) {
                      _verifyPin();
                    }
                  },
                ),
              ),

              const SizedBox(height: 10),

              // ============================================================
              // BUTTONS
              // ============================================================
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: const Text('Cancel'),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: FilledButton(
                      onPressed: pin.length == 4 ? _verifyPin : null,
                      child: const Text('Confirm'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
