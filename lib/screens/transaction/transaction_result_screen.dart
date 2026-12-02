import 'package:flutter/material.dart';

import '../../services/transaction_service.dart';
import 'transaction_receipt_screen.dart';

enum TransactionOutcome { success, pending, failed }

class TransactionResultScreen extends StatefulWidget {
  final WalletTransactionItem transaction;

  const TransactionResultScreen({super.key, required this.transaction});

  @override
  State<TransactionResultScreen> createState() =>
      _TransactionResultScreenState();
}

class _TransactionResultScreenState extends State<TransactionResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  WalletTransactionItem get transaction => widget.transaction;

  TransactionOutcome get outcome {
    switch (transaction.status.toLowerCase().trim()) {
      case 'completed':
      case 'success':
      case 'successful':
        return TransactionOutcome.success;

      case 'failed':
      case 'reversed':
      case 'refunded':
        return TransactionOutcome.failed;

      default:
        // Never show success or failure for an unknown status.
        return TransactionOutcome.pending;
    }
  }

  bool get isSuccess => outcome == TransactionOutcome.success;
  bool get isPending => outcome == TransactionOutcome.pending;
  bool get isFailed => outcome == TransactionOutcome.failed;

  Color get _accentColor {
    if (isSuccess) return const Color(0xFF00B96B);
    if (isPending) return const Color(0xFFFFA726);
    return const Color(0xFFE53935);
  }

  IconData get _statusIcon {
    if (isSuccess) return Icons.check_rounded;
    if (isPending) return Icons.hourglass_top_rounded;
    return Icons.close_rounded;
  }

  String get _title {
    if (isSuccess) return 'Transaction Successful!';
    if (isPending) return 'Transaction Pending';
    return 'Transaction Failed';
  }

  String get _message {
    if (isSuccess) {
      return 'Your transaction has been completed successfully. Thank you for using HYELL!';
    }

    if (isPending) {
      return 'Your transaction is still being processed. Please check your transaction history for updates.';
    }

    final reason = transaction.failureReason?.trim();

    if (reason != null && reason.isNotEmpty) {
      return reason;
    }

    return 'Unfortunately, your transaction could not be completed. Please check your transaction history.';
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );

    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _viewReceipt() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionReceiptScreen(transaction: transaction),
      ),
    );
  }

  void _finish() {
    Navigator.pop(context);
  }

  Widget _buildStatusAnimation() {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Column(
        children: [
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _accentColor.withValues(alpha: 0.10),
            ),
            child: Center(
              child: Container(
                width: 98,
                height: 98,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _accentColor,
                  boxShadow: [
                    BoxShadow(
                      color: _accentColor.withValues(alpha: 0.25),
                      blurRadius: 25,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: Icon(_statusIcon, color: Colors.white, size: 62),
              ),
            ),
          ),

          if (isSuccess) ...[
            const SizedBox(height: 18),
            const Text('💐 🌸 🌷', style: TextStyle(fontSize: 31)),
          ],
        ],
      ),
    );
  }

  Widget _buildRewardsVideoSpace() {
    return Container(
      height: 112,
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
        ),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.play_circle_outline_rounded,
            size: 30,
            color: Color(0xFF00B96B),
          ),
          SizedBox(height: 5),
          Text(
            'HYELL Rewards',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          SizedBox(height: 3),
          Text(
            'Rewards and offers coming here',
            style: TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 20),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      const SizedBox(height: 20),

                      _buildStatusAnimation(),

                      const SizedBox(height: 28),

                      Text(
                        _title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        _message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),

                      const SizedBox(height: 28),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'TRANSACTION AMOUNT',
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),

                            const SizedBox(height: 9),

                            Text(
                              transaction.formattedAmount,
                              style: const TextStyle(
                                fontSize: 29,
                                fontWeight: FontWeight.w900,
                              ),
                            ),

                            const SizedBox(height: 14),

                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                transaction.status.toUpperCase(),
                                style: TextStyle(
                                  color: _accentColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            const Divider(),

                            const SizedBox(height: 12),

                            Text(
                              transaction.displayTitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),

                            if (transaction.reference.isNotEmpty) ...[
                              const SizedBox(height: 9),
                              Text(
                                'Reference: ${transaction.reference}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed: _viewReceipt,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF00B96B),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: const Text(
                            'View Receipt',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton(
                          onPressed: _finish,
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: const Text(
                            'Done',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Reserved space for the HYELL rewards video.
            _buildRewardsVideoSpace(),
          ],
        ),
      ),
    );
  }
}
