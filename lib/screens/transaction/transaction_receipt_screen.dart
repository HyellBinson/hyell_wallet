import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../services/transaction_service.dart';

class TransactionReceiptScreen extends StatefulWidget {
  final WalletTransactionItem transaction;

  const TransactionReceiptScreen({super.key, required this.transaction});

  @override
  State<TransactionReceiptScreen> createState() =>
      _TransactionReceiptScreenState();
}

class _TransactionReceiptScreenState extends State<TransactionReceiptScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey _receiptKey = GlobalKey();

  bool _sharing = false;
  String? _sharingType;

  late final AnimationController _flowerController;

  WalletTransactionItem get transaction => widget.transaction;

  @override
  void initState() {
    super.initState();

    _flowerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _flowerController.dispose();
    super.dispose();
  }

  Color get _statusColor {
    switch (transaction.status.toLowerCase()) {
      case 'completed':
      case 'success':
        return const Color(0xFF20B875);
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  String get _dateTime {
    final date = transaction.createdAt?.toLocal();
    if (date == null) return 'Date unavailable';

    String two(int value) => value.toString().padLeft(2, '0');

    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  String get _safeFileName {
    final value = transaction.reference.isEmpty
        ? transaction.id
        : transaction.reference;

    return value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _finishSharing() {
    if (!mounted) return;

    setState(() {
      _sharing = false;
      _sharingType = null;
    });
  }

  // SHARE RECEIPT AS PDF
  Future<void> _shareReceiptAsPdf() async {
    if (_sharing) return;

    setState(() {
      _sharing = true;
      _sharingType = 'PDF';
    });

    try {
      final document = pw.Document();

      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Padding(
            padding: const pw.EdgeInsets.all(32),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(
                    'HYELL',
                    style: pw.TextStyle(
                      fontSize: 30,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Center(child: pw.Text('TRANSACTION RECEIPT')),
                pw.SizedBox(height: 28),
                pw.Divider(),
                pw.SizedBox(height: 20),
                pw.Center(
                  child: pw.Text(
                    transaction.formattedAmount,
                    style: pw.TextStyle(
                      fontSize: 28,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Center(
                  child: pw.Text('Status: ${transaction.status.toUpperCase()}'),
                ),
                pw.SizedBox(height: 24),
                pw.Divider(),
                _pdfRow('Description', transaction.displayTitle),
                _pdfRow('Transaction type', transaction.type),
                _pdfRow('Date', _dateTime),
                _pdfRow('Reference', transaction.reference),
                _pdfRow('Transaction ID', transaction.id),
                pw.SizedBox(height: 28),
                pw.Divider(),
                pw.Center(
                  child: pw.Text(
                    'Thank you for using HYELL Wallet.',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final directory = await getTemporaryDirectory();

      final file = File('${directory.path}/HYELL_Receipt_$_safeFileName.pdf');

      await file.writeAsBytes(await document.save());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'HYELL transaction receipt',
          text: 'HYELL Wallet transaction receipt',
        ),
      );
    } catch (error) {
      _showError('Could not share PDF receipt: $error');
    } finally {
      _finishSharing();
    }
  }

  // SHARE RECEIPT AS PNG IMAGE
  Future<void> _shareReceiptAsImage() async {
    if (_sharing) return;

    setState(() {
      _sharing = true;
      _sharingType = 'Image';
    });

    try {
      await WidgetsBinding.instance.endOfFrame;

      final renderObject = _receiptKey.currentContext?.findRenderObject();

      if (renderObject is! RenderRepaintBoundary ||
          !renderObject.attached ||
          renderObject.size.isEmpty) {
        throw Exception('Receipt is not ready to capture.');
      }

      final ui.Image image = await renderObject.toImage(pixelRatio: 3.0);

      try {
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

        if (byteData == null) {
          throw Exception('Could not generate receipt image.');
        }

        final directory = await getTemporaryDirectory();

        final file = File('${directory.path}/HYELL_Receipt_$_safeFileName.png');

        await file.writeAsBytes(
          byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          ),
          flush: true,
        );

        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'image/png')],
            subject: 'HYELL transaction receipt',
            text: 'HYELL Wallet transaction receipt',
          ),
        );
      } finally {
        image.dispose();
      }
    } catch (error) {
      _showError('Could not share receipt image: $error');
    } finally {
      _finishSharing();
    }
  }

  pw.Widget _pdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 10),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 125,
            child: pw.Text(
              label,
              style: const pw.TextStyle(color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value.isEmpty ? 'Not available' : value,
              textAlign: pw.TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value.isEmpty ? 'Not available' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ORIGINAL RECEIPT DESIGN WITH HYELL APP LOGO
  Widget _buildReceipt() {
    return Column(
      children: [
        const SizedBox(height: 12),

        // HYELL APP LOGO
        Image.asset(
          'assets/images/hyell_logo.png',
          width: 58,
          height: 58,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(
              Icons.account_balance_wallet_rounded,
              size: 48,
              color: Color(0xFF20B875),
            );
          },
        ),

        const SizedBox(height: 12),

        const Center(
          child: Text(
            'HYELL',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 28),

        Center(
          child: Text(
            transaction.formattedAmount,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 12),

        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              transaction.status.toUpperCase(),
              style: TextStyle(
                color: _statusColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),

        const SizedBox(height: 30),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _detail('Description', transaction.displayTitle),
                const Divider(height: 1),
                _detail('Transaction type', transaction.type),
                const Divider(height: 1),
                _detail('Date', _dateTime),
                const Divider(height: 1),
                _detail('Reference', transaction.reference),
                const Divider(height: 1),
                _detail('Transaction ID', transaction.id),
              ],
            ),
          ),
        ),

        const SizedBox(height: 22),

        const Center(
          child: Text(
            'Thank you for using HYELL Wallet.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction receipt'),
        actions: [
          IconButton(
            onPressed: _sharing ? null : _shareReceiptAsPdf,
            tooltip: 'Share PDF receipt',
            icon: _sharing && _sharingType == 'PDF'
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share_rounded),
          ),
        ],
      ),

      body: Stack(
        children: [
          // ORIGINAL RECEIPT CONTENT
          ListView(
            padding: const EdgeInsets.all(20),
            children: [
              RepaintBoundary(
                key: _receiptKey,
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: _buildReceipt(),
                ),
              ),

              const SizedBox(height: 22),

              FilledButton.icon(
                onPressed: _sharing ? null : _shareReceiptAsImage,
                icon: _sharing && _sharingType == 'Image'
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.image_rounded),
                label: Text(
                  _sharing && _sharingType == 'Image'
                      ? 'Preparing image...'
                      : 'Share as Image',
                ),
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _sharing ? null : _shareReceiptAsPdf,
                icon: _sharing && _sharingType == 'PDF'
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.picture_as_pdf_rounded),
                label: Text(
                  _sharing && _sharingType == 'PDF'
                      ? 'Preparing PDF...'
                      : 'Share PDF receipt',
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),

          // FALLING FLOWERS BACKGROUND ANIMATION
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _flowerController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _FallingFlowersPainter(
                      progress: _flowerController.value,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// FALLING FLOWERS ANIMATION

class _FallingFlowersPainter extends CustomPainter {
  final double progress;

  _FallingFlowersPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    const flowerCount = 24;

    final colors = [
      const Color(0xFFFF5C8A), // Pink
      const Color(0xFFB66DFF), // Purple
      const Color(0xFFFF9F43), // Orange
      const Color(0xFFFFD166), // Golden yellow
      const Color(0xFF20B875), // Emerald
      const Color(0xFF45B7D1), // Sky blue
      const Color(0xFFFF6B6B), // Coral
    ];

    for (int i = 0; i < flowerCount; i++) {
      final seed = i * 37.7;

      final startX = (math.sin(seed) * 0.5 + 0.5) * size.width;

      final startY = (i * 0.19) % 1.0;

      final y = ((startY + progress) % 1.0) * size.height;

      final sway = math.sin((progress * math.pi * 4) + seed) * 22;

      final x = startX + sway;

      final opacity = 0.65 + (0.20 * math.sin(seed).abs());

      final flowerSize = 4.0 + (i % 4) * 1.3;

      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      canvas.save();

      canvas.translate(x, y);
      canvas.rotate(progress * math.pi * 2 + seed);

      // Five colourful flower petals.
      for (int petal = 0; petal < 5; petal++) {
        final angle = petal * (math.pi * 2 / 5);

        final petalX = math.cos(angle) * flowerSize;
        final petalY = math.sin(angle) * flowerSize;

        canvas.drawCircle(Offset(petalX, petalY), flowerSize * 0.48, paint);
      }

      // Golden flower center.
      canvas.drawCircle(
        Offset.zero,
        flowerSize * 0.35,
        Paint()..color = const Color(0xFFFFD166).withValues(alpha: 0.95),
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _FallingFlowersPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
