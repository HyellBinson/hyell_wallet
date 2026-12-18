import 'package:flutter/material.dart';

import '../services/transaction_service.dart';

class TransactionHistoryTile extends StatelessWidget {
  final WalletTransactionItem transaction;

  const TransactionHistoryTile({super.key, required this.transaction});

  String get _description {
    final description = transaction.description.trim();

    if (description.isNotEmpty) return description;

    return '${transaction.type.toUpperCase()} transaction';
  }

  String get _networkAsset {
    final text = _description.toLowerCase();

    if (text.contains('mtn')) {
      return 'assets/images/networks/mtn.png';
    }

    if (text.contains('airtel')) {
      return 'assets/images/networks/airtel.png';
    }

    if (text.contains('glo')) {
      return 'assets/images/networks/glo.png';
    }

    if (text.contains('9mobile') || text.contains('t2mobile')) {
      return 'assets/images/networks/T2mobile.png';
    }

    return '';
  }

  String get _status {
    switch (transaction.status.toLowerCase()) {
      case 'completed':
      case 'success':
      case 'successful':
        return 'Successful';
      case 'pending':
        return 'Pending';
      case 'failed':
      case 'failure':
        return 'Failed';
      default:
        return transaction.status;
    }
  }

  String get _safeFailureReason {
    final reason = transaction.failureReason?.trim() ?? '';

    if (reason.isEmpty) return '';

    final normalized = reason.toLowerCase();

    // Product restrictions and unavailable plans.
    if (normalized.contains('whitelisted customers') ||
        normalized.contains('plan not available') ||
        normalized.contains('product is currently not available') ||
        normalized.contains('data service is temporarily unavailable')) {
      return 'This data plan is currently unavailable. Please try another plan.';
    }

    // Provider balance problems.
    if (normalized.contains('wallet balance is insufficient') ||
        normalized.contains('insufficient wallet balance') ||
        normalized.contains('insufficient balance')) {
      return 'The service could not complete this purchase. Please try again later.';
    }

    // Never expose raw provider responses or technical errors.
    if (normalized.contains('smeapi') ||
        normalized.contains('provider_response') ||
        normalized.contains('api_response') ||
        normalized.contains('http error') ||
        normalized.contains('traceback') ||
        normalized.contains('"status"') ||
        normalized.contains('exception')) {
      return 'Your transaction could not be completed. Please contact HYELL support if you need assistance.';
    }

    // Avoid exposing unrecognized provider errors.
    return 'Your transaction could not be completed. Please contact HYELL support if you need assistance.';
  }

  Color _statusColor(ColorScheme colors) {
    switch (_status.toLowerCase()) {
      case 'successful':
        return const Color(0xFF00A843);
      case 'pending':
        return Colors.orange;
      case 'failed':
        return colors.error;
      default:
        return colors.onSurfaceVariant;
    }
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Date unavailable';

    final date = value.toLocal();
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final transactionDay = DateTime(date.year, date.month, date.day);

    String dayLabel;

    if (transactionDay == today) {
      dayLabel = 'Today';
    } else if (transactionDay == today.subtract(const Duration(days: 1))) {
      dayLabel = 'Yesterday';
    } else {
      dayLabel =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$dayLabel • $hour:$minute';
  }

  void _showDetails(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Transaction details',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    '₦${transaction.amount.abs().toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    _status,
                    style: TextStyle(
                      color: _statusColor(colors),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _DetailRow(label: 'Description', value: _description),
                if (transaction.recipient?.isNotEmpty == true)
                  _DetailRow(label: 'Recipient', value: transaction.recipient!),
                if (transaction.provider?.isNotEmpty == true)
                  _DetailRow(label: 'Provider', value: transaction.provider!),
                _DetailRow(label: 'Reference', value: transaction.reference),
                _DetailRow(
                  label: 'Date',
                  value: _formatDate(transaction.createdAt),
                ),
                if (_safeFailureReason.isNotEmpty)
                  _DetailRow(
                    label: 'Failure reason',
                    value: _safeFailureReason,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final asset = _networkAsset;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showDetails(context),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: asset.isEmpty
                    ? Icon(
                        Icons.receipt_long_outlined,
                        color: colors.onSurfaceVariant,
                      )
                    : Image.asset(
                        asset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.receipt_long_outlined,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (transaction.recipient?.isNotEmpty == true) ...[
                      const SizedBox(height: 4),
                      Text(
                        transaction.recipient!,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      _status,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _statusColor(colors),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '-₦${transaction.amount.abs().toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _formatDate(transaction.createdAt),
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 17,
                    color: colors.onSurfaceVariant,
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

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
