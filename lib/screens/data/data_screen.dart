import 'package:flutter/material.dart';
import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

import '../data/data_plan.dart';
import '../data/data_history_screen.dart';
import 'data_service.dart';

import '../../widgets/enter_pin_sheet.dart';
import '../../models/transaction_model.dart';
import '../../widgets/hyell_loader.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';
import '../security/transaction_pin_setup_screen.dart';

import '../../screens/home/widgets/marketing_campaign_banner.dart';

import 'package:hyell_wallet/services/transaction_service.dart';
import 'package:hyell_wallet/screens/transaction/transaction_result_screen.dart';

String? detectNigerianNetwork(String number) {
  // Only accept Nigerian local mobile numbers.
  if (number.length != 11 || !RegExp(r'^0[0-9]{10}$').hasMatch(number)) {
    return null;
  }

  // 0702 has multiple allocations, so check its
  // five-digit ranges before checking normal prefixes.
  if (number.startsWith('07025') || number.startsWith('07026')) {
    return 'MTN';
  }

  // Other 0702 allocations are not classified as MTN.
  if (number.startsWith('0702')) {
    return null;
  }

  const Map<String, List<String>> networkPrefixes = {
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

    // T2mobile is the successor brand to 9mobile.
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

String? validateDataPhoneNumber(String number, String network) {
  if (number.length != 11) {
    return 'Phone number must contain exactly 11 digits.';
  }

  if (!number.startsWith('0')) {
    return 'Enter a valid Nigerian phone number.';
  }

  final detectedNetwork = detectNigerianNetwork(number);

  if (detectedNetwork == null) {
    return 'We could not identify this number’s network.';
  }

  if (detectedNetwork.toLowerCase() != network.toLowerCase()) {
    return 'This number appears to belong to $detectedNetwork, not $network.';
  }

  return null;
}

class DataScreen extends StatefulWidget {
  final bool isClaimingBonus;
  const DataScreen({super.key, this.isClaimingBonus = false});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  String? selectedNetwork;
  String? selectedPlanId;
  String phoneNumber = '';
  String selectedPlanCategory = 'All';

  List<DataPlan> plans = [];
  bool isLoadingPlans = true;
  String? plansError;

  String? _idempotencyKey;
  String? _idempotencyRequest;

  DataPlan? get selectedPlan {
    if (selectedPlanId == null) return null;

    for (final plan in plans) {
      if (plan.id == selectedPlanId) return plan;
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() {
      isLoadingPlans = true;
      plansError = null;
    });

    try {
      final result = await DataService.getCatalogue();

      debugPrint('HYELL CATALOGUE COUNT: ${result.length}');

      for (final plan in result) {
        debugPrint(
          'PLAN: ${plan.data} | NETWORK: ${plan.network} | '
          'ACTIVE: ${plan.isActive} | PRICE: ${plan.price}',
        );
      }

      if (!mounted) return;

      setState(() {
        plans = result.where((plan) => plan.isActive).toList();
        isLoadingPlans = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        plansError = e.toString().replaceFirst('Exception: ', '');
        isLoadingPlans = false;
      });
    }
  }

  Future<void> _openTransactionResult(String reference) async {
    if (!mounted) return;

    WalletTransactionItem? transaction;

    // Allow a short time for the backend transaction record
    // to become available in transaction history.
    for (int attempt = 0; attempt < 3; attempt++) {
      try {
        final transactions = await TransactionService.getTransactions();

        for (final item in transactions) {
          if (item.reference.trim() == reference.trim()) {
            transaction = item;
            break;
          }
        }

        if (transaction != null) break;
      } catch (e) {
        debugPrint('HYELL: Could not fetch transaction: $e');
      }

      if (attempt < 2) {
        await Future.delayed(const Duration(milliseconds: 700));
      }
    }

    if (!mounted) return;

    if (transaction == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your transaction was submitted, but its receipt is not available yet. Check your transaction history.',
          ),
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionResultScreen(transaction: transaction!),
      ),
    );
  }

  Future<void> _confirmPurchase(DataPlan plan) async {
    // 1. Validate the recipient's phone number and network.
    final validationError = validateDataPhoneNumber(
      phoneNumber.trim(),
      selectedNetwork ?? '',
    );

    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationError), backgroundColor: Colors.red),
      );
      return;
    }

    // 2. Ensure the user has configured a transaction PIN.
    try {
      final pinSetupCompleted = await _ensureTransactionPin();

      if (!pinSetupCompleted || !mounted) return;
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );

      return;
    }

    // 3. Request the transaction PIN.
    final transactionPin = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const EnterPinSheet(),
    );

    if (!mounted || transactionPin == null) return;

    // 4. Generate or reuse the idempotency key.
    // This prevents duplicate purchases if the request is retried.
    final requestIdentity = '${plan.id}|${phoneNumber.trim()}';

    if (_idempotencyRequest != requestIdentity || _idempotencyKey == null) {
      _idempotencyRequest = requestIdentity;
      _idempotencyKey = DataService.newIdempotencyKey();
    }

    try {
      // 5. Submit the purchase to the backend.
      final result = await DataService.purchase(
        planId: plan.id,
        phoneNumber: phoneNumber.trim(),
        transactionPin: transactionPin,
        idempotencyKey: _idempotencyKey!,
      );

      if (!mounted) return;

      final status = result.status.toLowerCase().trim();

      // 6. Handle successful purchases.
      if (status == 'completed' ||
          status == 'successful' ||
          status == 'success') {
        _idempotencyKey = null;
        _idempotencyRequest = null;

        await _openTransactionResult(result.reference);
      }
      // 7. Handle pending purchases.
      else if (status == 'pending') {
        // Keep the idempotency key while pending.
        // Do not generate a new key for the same purchase.
        await _openTransactionResult(result.reference);
      }
      // 8. Handle failed purchases.
      else if (status == 'failed') {
        _idempotencyKey = null;
        _idempotencyRequest = null;

        await _openTransactionResult(result.reference);
      }
      // 9. Handle any other unexpected status safely.
      else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Transaction status: ${result.status}. '
              'Please check your transaction history.',
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      // IMPORTANT:
      // Keep the same idempotency key after a timeout or connection error.
      // The backend/provider may have processed the purchase already.
      // Reusing the key prevents accidental duplicate purchases.

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // header
              // ===============================================================
              // Heder
              // =============================================================
              Row(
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
                      'Mobile Data',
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
                          builder: (_) => const DataHistoryScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'History',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ======================================================
              // Banner
              // =========================================================
              const DataScreenCampaignBanner(),

              const SizedBox(height: 22),
              // ======================================================
              // Select Network
              // =========================================================
              Text(
                'Select Network',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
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

              // ====================================================
              // Phone number
              // ======================================================
              if (selectedNetwork != null) ...[
                const SizedBox(height: 18),

                Text(
                  'Phone number',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 10),

                _PhoneNumberField(
                  network: selectedNetwork!,
                  onChanged: (value) {
                    setState(() {
                      phoneNumber = value;
                    });
                  },
                ),

                const SizedBox(height: 20),

                if (widget.isClaimingBonus)
                  _BonusClaimSection(
                    phoneNumber: phoneNumber,
                    network: selectedNetwork!,
                  )
                else
                  _DataPlansSection(
                    selectedCategory: selectedPlanCategory,
                    onCategoryChanged: (category) {
                      setState(() {
                        selectedPlanCategory = category;
                        selectedPlanId = null;
                      });
                    },
                    selectedNetwork: selectedNetwork!,
                    plans: plans,
                    selectedPlanId: selectedPlanId,
                    isLoading: isLoadingPlans,
                    error: plansError,
                    onRetry: _loadPlans,
                    onPlanSelected: (planId) {
                      final plan = plans.firstWhere((p) => p.id == planId);
                      setState(() {
                        selectedPlanId = planId;
                      });
                      _showPurchaseSheet(context, plan);
                    },
                  ),
              ],

              // ===========================================================
              // Data Plans
              // ===========================================================
            ],
          ),
        ),
      ),
    );
  }

  void _showPurchaseSheet(BuildContext context, DataPlan plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.50,
          minChildSize: 0.35,
          maxChildSize: 0.85,
          expand: false,
          builder: (context, scrollController) {
            return _PurchaseBottomSheet(
              network: selectedNetwork!,
              phoneNumber: phoneNumber,
              plan: plan,
              scrollController: scrollController,
              onConfirm: () => _confirmPurchase(plan),
            );
          },
        );
      },
    );
  }

  Future<bool> _ensureTransactionPin() async {
    final hasPin = await AuthService.hasTransactionPin();

    if (hasPin) return true;
    if (!mounted) return false;

    final profile = await AuthService.getMe();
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
}

class _PurchaseBottomSheet extends StatelessWidget {
  final String network;
  final String phoneNumber;
  final DataPlan plan;
  final ScrollController scrollController;
  final Future<void> Function() onConfirm;

  const _PurchaseBottomSheet({
    required this.network,
    required this.phoneNumber,
    required this.plan,
    required this.scrollController,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          Center(
            child: Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: colors.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Purchase Data',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _SummaryItem(title: 'Network', value: network),
              ),

              Expanded(
                child: _SummaryItem(
                  title: 'Phone',
                  value: phoneNumber.isEmpty ? 'Not entered' : phoneNumber,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _SummaryItem(title: 'Data', value: plan.data),
              ),

              Expanded(
                child: _SummaryItem(title: 'Validity', value: plan.validity),
              ),
            ],
          ),

          const SizedBox(height: 22),

          Divider(color: colors.outlineVariant),

          const SizedBox(height: 14),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),

              Text(
                '₦${plan.price.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: colors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: phoneNumber.trim().isEmpty
                  ? null
                  : () async {
                      Navigator.pop(context);
                      await onConfirm();
                    },
              child: const Text(
                'Confirm',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// pin

// pin

class _PurchaseSummary extends StatelessWidget {
  final String network;
  final String phoneNumber;
  final DataPlan plan;

  const _PurchaseSummary({
    required this.network,
    required this.phoneNumber,
    required this.plan,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Purchase Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _SummaryItem(title: 'Network', value: network),
              ),

              Expanded(
                child: _SummaryItem(
                  title: 'Phone',
                  value: phoneNumber.isEmpty ? 'Not entered' : phoneNumber,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _SummaryItem(title: 'Data', value: plan.data),
              ),

              Expanded(
                child: _SummaryItem(title: 'Validity', value: plan.validity),
              ),
            ],
          ),

          const SizedBox(height: 18),

          const Divider(),

          const SizedBox(height: 12),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),

              Text(
                '₦${plan.price.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: colors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: phoneNumber.trim().isEmpty
                  ? null
                  : () {
                      // Purchase logic will come here.
                    },
              child: const Text('Buy Data'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String title;
  final String value;

  const _SummaryItem({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

// ===================================================================
// _Network tile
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
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.dividerDark
                : AppColors.divider,
            width: 2,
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

  const _PhoneNumberField({required this.network, required this.onChanged});

  @override
  State<_PhoneNumberField> createState() => _PhoneNumberFieldState();
}

class _PhoneNumberFieldState extends State<_PhoneNumberField> {
  final TextEditingController _phoneController = TextEditingController();

  static const String _savedPhoneKey = 'hyell_last_data_phone';

  @override
  void initState() {
    super.initState();

    _phoneController.addListener(_handlePhoneChange);

    _restoreLastNumber();
  }

  Future<void> _restoreLastNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNumber = prefs.getString(_savedPhoneKey);

    if (!mounted || savedNumber == null || _phoneController.text.isNotEmpty) {
      return;
    }

    _phoneController.text = savedNumber;
  }

  void _handlePhoneChange() {
    final number = _phoneController.text;

    widget.onChanged(number);

    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(_savedPhoneKey, number);
    });
  }

  String _normalizePhoneNumber(String value) {
    String digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.startsWith('234') && digits.length == 13) {
      digits = '0${digits.substring(3)}';
    } else if (digits.length == 10) {
      digits = '0$digits';
    }

    if (digits.length > 11) {
      digits = digits.substring(0, 11);
    }

    return digits;
  }

  Future<void> _pickContact() async {
    final permission = await FlutterContacts.permissions.request(
      PermissionType.read,
    );

    if (permission != PermissionStatus.granted) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact permission is required.')),
      );
      return;
    }

    final contact = await FlutterContacts.native.showPicker(
      properties: {ContactProperty.phone},
    );

    if (!mounted || contact == null || contact.phones.isEmpty) {
      return;
    }

    _phoneController.text = _normalizePhoneNumber(contact.phones.first.number);
  }

  @override
  void dispose() {
    _phoneController.removeListener(_handlePhoneChange);
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final number = _phoneController.text;

    final error = number.isEmpty
        ? null
        : validateDataPhoneNumber(number, widget.network);

    return TextField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      maxLength: 11,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(11),
      ],
      decoration: InputDecoration(
        hintText: 'Enter 11-digit phone number',
        counterText: '',
        errorText: error,

        prefixIcon: Padding(
          padding: const EdgeInsets.all(10),
          child: _NetworkLogo(network: widget.network),
        ),

        suffixIcon: IconButton(
          onPressed: _pickContact,
          icon: Icon(Icons.contacts_outlined, color: AppColors.primaryDark),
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

      case 'T2':
        return 'assets/images/networks/T2.png';

      default:
        return 'assets/images/networks/T2mobile.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(assetPath, width: 28, height: 28, fit: BoxFit.contain);
  }
}

// data plan section

class _DataPlansSection extends StatelessWidget {
  final String selectedNetwork;
  final List<DataPlan> plans;
  final String? selectedPlanId;
  final ValueChanged<String> onPlanSelected;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final String selectedCategory;
  final ValueChanged<String> onCategoryChanged;

  const _DataPlansSection({
    required this.selectedNetwork,
    required this.plans,
    required this.selectedPlanId,
    required this.onPlanSelected,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.selectedCategory,
    required this.onCategoryChanged,
  });

  bool _matchesCategory(DataPlan plan) {
    final category = plan.category.trim().toLowerCase();

    final validity = plan.validity.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );

    switch (selectedCategory) {
      case 'Hot':
        return plan.isHot;

      case 'Recommended':
        return plan.isRecommended;

      case 'Daily':
        return ['daily', '1day', '24hours', '1d'].contains(validity);

      case 'Weekly':
        return ['weekly', '7days', '1week', '7d', '1w'].contains(validity);

      case 'Monthly':
        return ['monthly', '30days', '1month', '30d', '1m'].contains(validity);

      case 'SME':
        return category == 'sme';

      case 'Gifting':
        return category == 'gifting';

      case 'Regular':
        return category == 'regular';

      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = selectedNetwork.trim().toLowerCase();

    final networkPlans = plans
        .where((plan) {
          final providerNetwork = plan.network.trim().toLowerCase();

          if (!plan.isActive) return false;

          switch (selected) {
            case 'mtn':
              return providerNetwork == 'mtn' ||
                  providerNetwork.startsWith('mtn-');

            case 'airtel':
              return providerNetwork == 'airtel' ||
                  providerNetwork.startsWith('airtel-');

            case 'glo':
              return providerNetwork == 'glo' ||
                  providerNetwork.startsWith('glo-');

            case 't2mobile':
            case 't2':
              return providerNetwork == 't2' ||
                  providerNetwork == 't2mobile' ||
                  providerNetwork.startsWith('t2-') ||
                  providerNetwork == '9mobile' ||
                  providerNetwork.startsWith('9mobile-');

            default:
              return providerNetwork == selected;
          }
        })
        .where(_matchesCategory)
        .toList();

    const categories = [
      'All',
      'Hot',
      'Daily',
      'Weekly',
      'Monthly',
      'SME',
      'Gifting',
      'Recommended',
      'Regular',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.dividerDark
              : AppColors.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$selectedNetwork Data Plans',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((category) {
                final isSelected = selectedCategory == category;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) => onCategoryChanged(category),
                    selectedColor: colors.primary.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected ? colors.primary : colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    side: BorderSide(
                      color: isSelected
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                    showCheckmark: false,
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          if (isLoading)
            SizedBox(
              width: double.infinity,
              height: 180,
              child: Center(
                child: HyellLoader(
                  size: 82,
                  showLabel: true,
                  label: 'Loading data plans...',
                ),
              ),
            )
          else if (error != null)
            SizedBox(
              width: double.infinity,
              height: 180,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 30,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Unable to load data plans.',
                      style: TextStyle(color: colors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onRetry,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          else if (networkPlans.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Text(
                  'No $selectedCategory plans available for $selectedNetwork.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onSurface),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 320 ? 2 : 3;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: networkPlans.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.82,
                  ),
                  itemBuilder: (context, index) {
                    final plan = networkPlans[index];

                    return _DataPlanCard(
                      data: plan.data,
                      validity: plan.validity,
                      price: plan.price,
                      isSelected: selectedPlanId == plan.id,
                      onTap: () => onPlanSelected(plan.id),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DataPlanCard extends StatelessWidget {
  final String data;
  final String validity;
  final double price;
  final bool isSelected;
  final VoidCallback onTap;

  const _DataPlanCard({
    required this.data,
    required this.validity,
    required this.price,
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
            color: isSelected ? colors.primary : colors.primary,
            width: 1,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                data,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                validity,
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Text(
                '₦${price.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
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
// data bonus

class _BonusClaimSection extends StatelessWidget {
  final String phoneNumber;
  final String network; // Assuming the network is T2 for the bonus claim.

  const _BonusClaimSection({required this.phoneNumber, required this.network});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final canClaim = phoneNumber.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.card_giftcard_rounded,
                  color: colors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'First Transaction Bonus',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your free data reward is ready.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '50 MB',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'FREE DATA BONUS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurfaceVariant,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: canClaim
                  ? () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) {
                          return _BonusClaimConfirmation(
                            phoneNumber: phoneNumber,
                            network: network,
                          );
                        },
                      );
                    }
                  : null,
              child: const Text(
                'Claim 50MB',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
// bonus claim section configuration

class _BonusClaimConfirmation extends StatelessWidget {
  final String phoneNumber;
  final String network;

  const _BonusClaimConfirmation({
    required this.phoneNumber,
    required this.network,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 160),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            const SizedBox(height: 20),

            Icon(Icons.card_giftcard_rounded, size: 42, color: colors.primary),

            const SizedBox(height: 12),

            const Text(
              'Claim 50MB Bonus',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),

            const SizedBox(height: 6),

            Text(
              'Confirm that you want to receive your free 50MB bonus on:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            ),

            const SizedBox(height: 14),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    network,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    phoneNumber,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '50MB â€¢ FREE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () async {
                  Navigator.pop(context);

                  final pinConfirmed = await showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const EnterPinSheet(),
                  );

                  if (pinConfirmed == true) {
                    if (!context.mounted) return;

                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TransactionSuccess(
                          title: 'Bonus Activated!',
                          message:
                              'Your free 50 MB data bonus has been activated successfully.',
                        ),
                      ),
                    );

                    if (!context.mounted) return;

                    Navigator.pop(context, true);
                  }
                },
                child: const Text(
                  'Confirm Claim',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
            ),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// success sheet

class _BonusClaimSuccess extends StatelessWidget {
  final String phoneNumber;
  final String network;

  const _BonusClaimSuccess({required this.phoneNumber, required this.network});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_rounded, color: colors.primary, size: 30),
            ),

            const SizedBox(height: 14),

            const Text(
              '50MB Bonus Claimed!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),

            const SizedBox(height: 6),

            Text(
              'Your free data bonus has been sent to:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            ),

            const SizedBox(height: 14),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    network,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    phoneNumber,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '50MB â€¢ FREE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Done',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BonusPinSheet extends StatefulWidget {
  final String phoneNumber;
  final String network;

  const _BonusPinSheet({required this.phoneNumber, required this.network});

  @override
  State<_BonusPinSheet> createState() => _BonusPinSheetState();
}

class _BonusPinSheetState extends State<_BonusPinSheet> {
  String pin = '';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ============================================================
            // DRAG HANDLE
            // ============================================================
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            const SizedBox(height: 18),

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

            const SizedBox(height: 22),

            // ============================================================
            // HIDDEN PIN INPUT
            // ============================================================
            SizedBox(
              height: 1,
              width: 1,
              child: TextField(
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                onChanged: (value) {
                  setState(() {
                    pin = value;
                  });

                  if (value.length == 4) {
                    FocusScope.of(context).unfocus();
                  }
                },
              ),
            ),

            const SizedBox(height: 10),

            // ============================================================
            // CONFIRM BUTTON
            // ============================================================
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: pin.length == 4 ? _verifyPin : null,
                child: const Text(
                  'Confirm',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // ============================================================
            // CANCEL
            // ============================================================
            SizedBox(
              width: double.infinity,
              height: 42,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _verifyPin() {
    // We will connect this to the same saved transaction PIN.
  }
}
