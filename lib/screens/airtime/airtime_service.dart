import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../core/network/api_config.dart';
import '../../core/utils/nigerian_phone.dart';
import '../../services/auth_service.dart';

class AirtimePurchaseResult {
  final String reference;
  final String status;
  final String message;

  const AirtimePurchaseResult({
    required this.reference,
    required this.status,
    required this.message,
  });

  factory AirtimePurchaseResult.fromJson(Map<String, dynamic> json) {
    return AirtimePurchaseResult(
      reference: json['reference']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      message: json['message']?.toString() ?? 'Airtime purchase submitted.',
    );
  }
}

class AirtimeService {
  AirtimeService._();

  static Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  static String newIdempotencyKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  static String _getPurchaseError(
    Map<String, dynamic>? decoded, {
    required String fallback,
  }) {
    final detail = decoded?['detail']?.toString();

    if (detail != null && detail.isNotEmpty) {
      if (detail.toLowerCase().contains('pin')) {
        return 'Incorrect transaction PIN.';
      }
      return detail;
    }

    return fallback;
  }

  static Future<AirtimePurchaseResult> purchase({
    required String network,
    required int amount,
    required String phoneNumber,
    required String transactionPin,
    required String idempotencyKey,
  }) async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    const networkNames = {
      'MTN': 'mtn',
      'Glo': 'glo',
      'Airtel': 'airtel',
      'T2mobile': '9mobile',
    };

    final apiNetwork = networkNames[network];

    if (apiNetwork == null) {
      throw Exception('Please select a valid network.');
    }

    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/providers/airtime/purchase'),
            headers: _headers(token),
            body: jsonEncode({
              'network': apiNetwork,
              'amount': amount,
              'phone_number': NigerianPhone.toLocalFormat(phoneNumber),
              'transaction_pin': transactionPin,
              'idempotency_key': idempotencyKey,
            }),
          )
          .timeout(ApiConfig.requestTimeout);

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      final errorData = decoded is Map<String, dynamic> ? decoded : null;

      if (response.statusCode == 401) {
        final message = _getPurchaseError(
          errorData,
          fallback: 'Your session has expired. Please log in again.',
        );
        throw Exception(message);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          _getPurchaseError(
            errorData,
            fallback: 'Airtime purchase could not be submitted.',
          ),
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid airtime response received.');
      }

      return AirtimePurchaseResult.fromJson(decoded);
    } on TimeoutException {
      throw Exception(
        'The request timed out. Check your transaction history before retrying.',
      );
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned an invalid airtime response.');
    }
  }
}
