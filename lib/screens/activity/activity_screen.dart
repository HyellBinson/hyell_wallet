import 'package:flutter/material.dart';

import '../../services/transaction_service.dart';
import '../../services/deposit_service.dart';
import '../wallet/paystack_checkout_screen.dart';
import '../transaction/transaction_receipt_screen.dart';
import '../../widgets/hyell_loader.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String selectedFilter = 'All';
  late Future<List<WalletTransactionItem>> transactionsFuture;
  final Set<String> processingReferences = {};

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  void _loadTransactions() {
    transactionsFuture = TransactionService.getTransactions();
  }

  Future<void> _refresh() async {
    setState(_loadTransactions);
    try {
      await transactionsFuture;
    } catch (_) {
      // The FutureBuilder displays the error.
    }
  }

  List<WalletTransactionItem> _filter(
    List<WalletTransactionItem> transactions,
  ) {
    if (selectedFilter == 'All') return transactions;

    return transactions.where((item) {
      final text = '${item.type} ${item.description}'.toLowerCase();

      switch (selectedFilter) {
        case 'Data':
          return text.contains('data') || text.contains('bundle');
        case 'Airtime':
          return text.contains('airtime');
        case 'Wallet':
          return item.isDeposit ||
              text.contains('wallet') ||
              text.contains('withdraw');
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _verifyDeposit(WalletTransactionItem item) async {
    if (processingReferences.contains(item.reference)) return;

    setState(() => processingReferences.add(item.reference));

    try {
      final result = await DepositService.verify(reference: item.reference);
      if (!mounted) return;

      final status = result['status']?.toString().toLowerCase() ?? '';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'completed'
                ? 'Deposit confirmed. Your wallet has been updated.'
                : status == 'pending'
                ? 'Payment is still pending. Try again shortly.'
                : result['message']?.toString() ??
                      'Payment verification completed.',
          ),
        ),
      );

      await _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => processingReferences.remove(item.reference));
      }
    }
  }

  Future<void> _resumeDeposit(WalletTransactionItem item) async {
    final url = item.paymentUrl;
    if (url == null || !item.canResumePayment) {
      await _verifyDeposit(item);
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaystackCheckoutScreen(checkoutUri: uri),
      ),
    );

    if (!mounted) return;
    await _verifyDeposit(item);
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'success':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _transactionIcon(WalletTransactionItem item) {
    final text = '${item.type} ${item.description}'.toLowerCase();

    if (text.contains('data')) return Icons.wifi_rounded;
    if (text.contains('airtime')) return Icons.phone_android_rounded;
    if (item.isDeposit) return Icons.account_balance_wallet_rounded;
    if (item.isCredit) return Icons.south_west_rounded;
    return Icons.north_east_rounded;
  }

  Widget _transactionCard(WalletTransactionItem item) {
    final statusColor = _statusColor(item.status);
    final isProcessing = processingReferences.contains(item.reference);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TransactionReceiptScreen(transaction: item),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF171A1F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.formattedAmount,
                  style: TextStyle(
                    color: item.isCredit
                        ? const Color(0xFF35D07F)
                        : Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                if (item.isPending && item.isDeposit) ...[
                  if (item.canResumePayment)
                    TextButton(
                      onPressed: isProcessing
                          ? null
                          : () => _resumeDeposit(item),
                      child: const Text('Resume payment'),
                    ),
                  TextButton(
                    onPressed: isProcessing ? null : () => _verifyDeposit(item),
                    child: isProcessing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Verify payment'),
                  ),
                ],
              ],
            ),
            if (item.reference.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ref: ${item.reference}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const filters = ['All', 'Data', 'Airtime', 'Wallet'];

    return Scaffold(
      backgroundColor: const Color(0xFF0D0F12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0F12),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Activity History',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 55,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final filter = filters[index];
                final selected = selectedFilter == filter;

                return ChoiceChip(
                  label: Text(filter),
                  selected: selected,
                  onSelected: (_) => setState(() => selectedFilter = filter),
                  selectedColor: const Color(0xFF20B875),
                  backgroundColor: const Color(0xFF20242A),
                  labelStyle: TextStyle(
                    color: selected ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide.none,
                );
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<WalletTransactionItem>>(
              future: transactionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: HyellLoader(size: 100, color: Colors.white),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: Colors.white54,
                            size: 42,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            snapshot.error.toString().replaceFirst(
                              'Exception: ',
                              '',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: _refresh,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final all = snapshot.data ?? [];
                final filtered = _filter(all);

                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white30,
                          size: 48,
                        ),
                        SizedBox(height: 14),
                        Center(
                          child: Text(
                            'No transactions found',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                        SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Your wallet activity will appear here.',
                            style: TextStyle(color: Colors.white38),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final groups = <String, List<WalletTransactionItem>>{};
                for (final item in filtered) {
                  groups.putIfAbsent(item.formattedDate, () => []).add(item);
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 160),
                    children: [
                      for (final entry in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 12),
                          child: Text(
                            entry.key,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        for (final item in entry.value) _transactionCard(item),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
