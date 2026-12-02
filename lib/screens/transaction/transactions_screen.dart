import 'package:flutter/material.dart';

import '../../services/transaction_service.dart';
import 'transaction_receipt_screen.dart';
import 'package:hyell_wallet/widgets/hyell_loader.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late Future<List<WalletTransactionItem>> _transactionsFuture;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  void _loadTransactions() {
    _transactionsFuture = TransactionService.getTransactions();
  }

  Future<void> _refreshTransactions() async {
    setState(_loadTransactions);
    await _transactionsFuture;
  }

  String _category(WalletTransactionItem transaction) {
    final description = transaction.description.toLowerCase();
    final type = transaction.type.toLowerCase();

    if (description.contains('data') ||
        description.contains('internet') ||
        description.contains('bundle')) {
      return 'Data';
    }

    if (description.contains('airtime') || type.contains('airtime')) {
      return 'Airtime';
    }

    if (transaction.isDeposit || description.contains('deposit')) {
      return 'Deposits';
    }

    if (type == 'refund' ||
        type == 'cashback' ||
        type == 'reward' ||
        type == 'bonus' ||
        description.contains('refund') ||
        description.contains('reward')) {
      return 'Refunds & Rewards';
    }

    if (type == 'withdrawal' || description.contains('withdrawal')) {
      return 'Withdrawals';
    }

    return 'Other Transactions';
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Data':
        return Icons.wifi_rounded;
      case 'Airtime':
        return Icons.phone_android_rounded;
      case 'Deposits':
        return Icons.account_balance_wallet_rounded;
      case 'Refunds & Rewards':
        return Icons.redeem_rounded;
      case 'Withdrawals':
        return Icons.arrow_outward_rounded;
      default:
        return Icons.swap_horiz_rounded;
    }
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'Data':
        return Colors.blue;
      case 'Airtime':
        return Colors.orange;
      case 'Deposits':
        return Colors.green;
      case 'Refunds & Rewards':
        return Colors.purple;
      case 'Withdrawals':
        return Colors.red;
      default:
        return Colors.teal;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'successful':
      case 'success':
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  String _normalizedStatus(String status) {
    switch (status.toLowerCase()) {
      case 'successful':
      case 'success':
      case 'completed':
        return 'Success';
      case 'pending':
        return 'Pending';
      case 'failed':
        return 'Failed';
      default:
        return status.isEmpty
            ? 'Unknown'
            : status[0].toUpperCase() + status.substring(1);
    }
  }

  Map<String, Map<String, List<WalletTransactionItem>>> _groupTransactions(
    List<WalletTransactionItem> transactions,
  ) {
    final sorted = [...transactions];

    sorted.sort((a, b) {
      if (a.createdAt == null && b.createdAt == null) return 0;
      if (a.createdAt == null) return 1;
      if (b.createdAt == null) return -1;

      return b.createdAt!.compareTo(a.createdAt!);
    });

    final grouped = <String, Map<String, List<WalletTransactionItem>>>{};

    for (final transaction in sorted) {
      final day = transaction.formattedDate;
      final category = _category(transaction);

      grouped.putIfAbsent(day, () => {});
      grouped[day]!.putIfAbsent(category, () => []);
      grouped[day]![category]!.add(transaction);
    }

    return grouped;
  }

  Widget _buildStatusBadge(String status) {
    final color = _statusColor(status);
    final label = _normalizedStatus(status);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: theme.brightness == Brightness.dark
              ? color.withOpacity(0.95)
              : color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTransactionTile(
    WalletTransactionItem transaction,
    String category,
  ) {
    final theme = Theme.of(context);
    final color = _categoryColor(category);

    final extraDetails = <String>[
      if (transaction.provider != null &&
          transaction.provider!.trim().isNotEmpty)
        transaction.provider!,
      if (transaction.recipient != null &&
          transaction.recipient!.trim().isNotEmpty)
        transaction.recipient!,
    ];

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TransactionReceiptScreen(transaction: transaction),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_categoryIcon(category), color: color, size: 22),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.displayTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 5),

                  if (extraDetails.isNotEmpty)
                    Text(
                      extraDetails.join(' \u2022 '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),

                  const SizedBox(height: 6),

                  _buildStatusBadge(transaction.status),
                ],
              ),
            ),

            const SizedBox(width: 10),

            Text(
              transaction.formattedAmount,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: transaction.isCredit
                    ? Colors.green
                    : theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection(
    String category,
    List<WalletTransactionItem> transactions,
  ) {
    final theme = Theme.of(context);
    final color = _categoryColor(category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
          child: Row(
            children: [
              Icon(_categoryIcon(category), size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                category,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${transactions.length}',
                  style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        ...transactions.map(
          (transaction) => _buildTransactionTile(transaction, category),
        ),
      ],
    );
  }

  Widget _buildDaySection(
    String day,
    Map<String, List<WalletTransactionItem>> categories,
  ) {
    final theme = Theme.of(context);

    const categoryOrder = [
      'Data',
      'Airtime',
      'Deposits',
      'Refunds & Rewards',
      'Withdrawals',
      'Other Transactions',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Text(
            day,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        ...categoryOrder
            .where((category) => categories.containsKey(category))
            .map(
              (category) =>
                  _buildCategorySection(category, categories[category]!),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      appBar: AppBar(
        title: Text(
          'Transactions',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          IconButton(
            onPressed: () {
              setState(_loadTransactions);
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh transactions',
          ),
        ],
      ),

      body: FutureBuilder<List<WalletTransactionItem>>(
        future: _transactionsFuture,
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
                    const Icon(Icons.error_outline, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not load your transactions.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(_loadTransactions);
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final transactions = snapshot.data ?? [];

          if (transactions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 56,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No transactions yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your wallet activity will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final grouped = _groupTransactions(transactions);

          return RefreshIndicator(
            onRefresh: _refreshTransactions,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 30),
              children: grouped.entries.map((entry) {
                return _buildDaySection(entry.key, entry.value);
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}
