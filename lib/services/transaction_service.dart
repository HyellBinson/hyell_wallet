import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/network/api_config.dart';
import 'auth_service.dart';

class WalletTransactionItem {
  final String id;
  final String type;
  final double amount;
  final String status;
  final String reference;
  final String description;
  final DateTime? createdAt;

  final String? provider;
  final String? recipient;
  final String? failureReason;

  final String? paymentUrl;
  final DateTime? expiresAt;

  const WalletTransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.status,
    required this.reference,
    required this.description,
    required this.createdAt,
    this.provider,
    this.recipient,
    this.failureReason,
    this.paymentUrl,
    this.expiresAt,
  });

  factory WalletTransactionItem.fromJson(Map<String, dynamic> json) {
    final parsedAmount = double.tryParse(json['amount'].toString());

    if (parsedAmount == null || !parsedAmount.isFinite) {
      throw const FormatException('Invalid transaction amount.');
    }

    return WalletTransactionItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'transaction',
      amount: parsedAmount,
      status: json['status']?.toString() ?? 'unknown',
      reference: json['reference']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      provider: json['provider']?.toString(),
      recipient: json['recipient']?.toString(),
      failureReason: json['failure_reason']?.toString(),
      paymentUrl: json['payment_url']?.toString(),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
    );
  }

  bool get isCredit {
    const creditTypes = {
      'credit',
      'deposit',
      'refund',
      'cashback',
      'reward',
      'bonus',
    };

    return creditTypes.contains(type.toLowerCase());
  }

  bool get isPending => status.toLowerCase() == 'pending';

  bool get isDeposit {
    return type.toLowerCase() == 'deposit' ||
        description.toLowerCase().contains('deposit');
  }

  bool get canResumePayment {
    if (!isPending || !isDeposit || paymentUrl == null) {
      return false;
    }

    final uri = Uri.tryParse(paymentUrl!);

    if (uri == null || uri.scheme != 'https') return false;

    const allowedHosts = {'sandbox-pay.squadco.com', 'pay.squadco.com'};

    if (!allowedHosts.contains(uri.host)) return false;

    return expiresAt == null || expiresAt!.isAfter(DateTime.now());
  }

  String get displayTitle {
    if (description.trim().isNotEmpty) return description;

    switch (type.toLowerCase()) {
      case 'credit':
      case 'deposit':
        return 'Money received';
      case 'debit':
      case 'withdrawal':
        return 'Money sent';
      case 'refund':
        return 'Refund';
      default:
        return 'Wallet transaction';
    }
  }

  String get formattedAmount {
    final sign = isCredit ? '+' : '-';
    return '$sign\u20A6${amount.abs().toStringAsFixed(2)}';
  }

  String get formattedDate {
    if (createdAt == null) return 'Date unavailable';

    final date = createdAt!.toLocal();
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final transactionDay = DateTime(date.year, date.month, date.day);

    if (transactionDay == today) return 'Today';

    if (transactionDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String get subtitle {
    final normalizedStatus = status.toLowerCase();

    if (normalizedStatus == 'pending') {
      return '$formattedDate • Pending';
    }

    if (normalizedStatus == 'failed') {
      return '$formattedDate • Failed';
    }

    return formattedDate;
  }
}

class TransactionService {
  TransactionService._();

  static Future<List<WalletTransactionItem>> getTransactions() async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to view your transactions.');
    }

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/wallet/transactions'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode == 401) {
        await AuthService.logout();
        throw Exception('Your session has expired. Please log in again.');
      }

      if (response.statusCode != 200) {
        throw Exception('Could not load your transactions.');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw const FormatException(
          'Invalid transaction history received from server.',
        );
      }

      return decoded.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid transaction record received.');
        }
        return WalletTransactionItem.fromJson(item);
      }).toList();
    } on TimeoutException {
      throw Exception('The request timed out. Please try again.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned invalid transaction data.');
    }
  }
}
