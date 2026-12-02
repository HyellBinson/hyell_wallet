import 'package:flutter/material.dart';

import '../../../services/transaction_service.dart';
import 'transaction_title.dart';
import '../../transaction/transactions_screen.dart';
import '../../transaction/transaction_receipt_screen.dart';
import 'package:hyell_wallet/widgets/hyell_loader.dart';

class RecentTransaction extends StatefulWidget {
  const RecentTransaction({super.key});

  @override
  State<RecentTransaction> createState() => _RecentTransactionState();
}

class _RecentTransactionState extends State<RecentTransaction> {
  late Future<List<WalletTransactionItem>> _transactionsFuture;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  void _loadTransactions() {
    _transactionsFuture = TransactionService.getTransactions();
  }

  Future<void> _openAllTransactions() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const TransactionsScreen()));

    if (!mounted) return;

    setState(_loadTransactions);
  }

  Widget _buildTransactionTile(WalletTransactionItem transaction) {
    final description = transaction.description.toLowerCase();

    IconData icon = transaction.isCredit
        ? Icons.account_balance_wallet_rounded
        : Icons.swap_horiz_rounded;

    if (description.contains('data') || description.contains('internet')) {
      icon = Icons.wifi_rounded;
    } else if (description.contains('airtime')) {
      icon = Icons.phone_android_rounded;
    }

    return TransactionTile(
      icon: icon,
      iconColor: transaction.isCredit ? Colors.green : Colors.orange,
      title: transaction.displayTitle,
      subtitle: transaction.subtitle,
      amount: transaction.formattedAmount,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TransactionReceiptScreen(transaction: transaction),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Recent transactions',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      onPressed: _openAllTransactions,
                      child: const Text('See all'),
                    ),
                  ],
                ),
              ),
              FutureBuilder<List<WalletTransactionItem>>(
                future: _transactionsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: HyellLoader(size: 50, color: Colors.white),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text('Could not load transactions.'),
                          TextButton.icon(
                            onPressed: () {
                              setState(_loadTransactions);
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  final transactions = snapshot.data ?? [];

                  if (transactions.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Your transactions will appear here.'),
                    );
                  }

                  final recentTransactions = transactions.take(2).toList();

                  return Column(
                    children: [
                      for (int i = 0; i < recentTransactions.length; i++) ...[
                        _buildTransactionTile(recentTransactions[i]),
                        if (i != recentTransactions.length - 1)
                          Divider(
                            height: 1,
                            indent: 68,
                            endIndent: 16,
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
