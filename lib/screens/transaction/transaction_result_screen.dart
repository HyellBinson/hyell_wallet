import 'package:flutter/material.dart';

import '../../services/transaction_service.dart';
import 'transaction_receipt_screen.dart';
import '../../screens/home/widgets/marketing_campaign_banner.dart';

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

    final reason = transaction.failureReason?.trim().toLowerCase() ?? '';

    if (reason.contains('whitelisted customers') ||
        reason.contains('plan not available') ||
        reason.contains('product is currently not available') ||
        reason.contains('data service is temporarily unavailable')) {
      return 'This data plan is currently unavailable. Please choose another plan.';
    }

    if (reason.contains('wallet balance is insufficient') ||
        reason.contains('insufficient wallet balance') ||
        reason.contains('insufficient balance')) {
      return 'The service could not complete this purchase. Please try again later.';
    }

    return 'Your transaction could not be completed. Please contact HYELL support if you need assistance.';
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
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: _RewardsCelebration(),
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

class _RewardsCelebration extends StatefulWidget {
  const _RewardsCelebration();

  @override
  State<_RewardsCelebration> createState() => _RewardsCelebrationState();
}

class _RewardsCelebrationState extends State<_RewardsCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _floatAnimation;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(
      begin: -7,
      end: 7,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _pulseAnimation = Tween<double>(
      begin: 0.97,
      end: 1.04,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _floatingIcon(
    IconData icon,
    Color color,
    double size,
    double direction,
  ) {
    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatAnimation.value * direction),
          child: child,
        );
      },
      child: Icon(icon, color: color, size: size),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 158,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF064D30), Color(0xFF087B42), Color(0xFF00A951)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00C853).withOpacity(0.18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative glowing circles.
          Positioned(
            top: -35,
            right: -20,
            child: Container(
              width: 115,
              height: 115,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            bottom: -55,
            left: -25,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.06),
              ),
            ),
          ),

          // Floating decorations.
          Positioned(
            left: 22,
            top: 24,
            child: _floatingIcon(
              Icons.local_florist_rounded,
              const Color(0xFFFFD8E5),
              23,
              1,
            ),
          ),
          Positioned(
            right: 25,
            top: 35,
            child: _floatingIcon(
              Icons.auto_awesome_rounded,
              const Color(0xFFFFE69A),
              22,
              -1,
            ),
          ),
          Positioned(
            left: 48,
            bottom: 20,
            child: _floatingIcon(
              Icons.auto_awesome_rounded,
              const Color(0xFFB9FFD2),
              15,
              -1,
            ),
          ),
          Positioned(
            right: 55,
            bottom: 18,
            child: _floatingIcon(
              Icons.local_florist_rounded,
              const Color(0xFFFFD8E5),
              18,
              1,
            ),
          ),

          // Main animated gift icon.
          Center(
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: child,
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.25)),
                    ),
                    child: const Icon(
                      Icons.card_giftcard_rounded,
                      color: Color(0xFFFFE69A),
                      size: 27,
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'GOOD THINGS KEEP COMING!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'More value. Less spending.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.82),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
