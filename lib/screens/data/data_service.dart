import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../core/network/api_config.dart';
import '../../core/utils/nigerian_phone.dart';
import '../../services/auth_service.dart';
import 'data_plan.dart';

class DataPurchaseResult {
  final String reference;
  final String status;
  final String message;

  const DataPurchaseResult({
    required this.reference,
    required this.status,
    required this.message,
  });

  factory DataPurchaseResult.fromJson(Map<String, dynamic> json) {
    return DataPurchaseResult(
      reference: json['reference']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      message: json['message']?.toString() ?? 'Purchase submitted.',
    );
  }
}

class DataService {
  DataService._();

  static Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  static Future<List<DataPlan>> getCatalogue() async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/providers/catalogue'),
            headers: _headers(token),
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode == 401) {
        await AuthService.logout();
        throw Exception('Your session has expired. Please log in again.');
      }

      if (response.statusCode != 200) {
        throw Exception('Could not load available data plans.');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw const FormatException('Invalid data catalogue received.');
      }

      return decoded.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid data plan received.');
        }
        return DataPlan.fromJson(item);
      }).toList();
    } on TimeoutException {
      throw Exception('Loading data plans timed out. Please try again.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned invalid data plans.');
    }
  }

  static String _createIdempotencyKey() {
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
    final detail = decoded?['detail']?.toString().trim();

    if (detail == null || detail.isEmpty) {
      return fallback;
    }

    final normalized = detail.toLowerCase();

    // Preserve transaction PIN feedback.
    if (normalized.contains('pin')) {
      return 'Incorrect transaction PIN.';
    }

    // SME API and other provider availability errors.
    if (normalized.contains('whitelisted customers') ||
        normalized.contains('plan not available') ||
        normalized.contains('product is currently not available') ||
        normalized.contains('data service is temporarily unavailable')) {
      return 'This data plan is currently unavailable. Please choose another plan.';
    }

    // Provider balance errors.
    if (normalized.contains('insufficient balance') ||
        normalized.contains('wallet balance is insufficient')) {
      return 'This service is temporarily unavailable. Please try another plan.';
    }

    // Never expose raw provider responses or technical errors.
    if (normalized.contains('smeapi') ||
        normalized.contains('datahouse') ||
        normalized.contains('nearlyfree') ||
        normalized.contains('gsubz') ||
        normalized.contains('provider_response') ||
        normalized.contains('api_response') ||
        normalized.contains('http error') ||
        normalized.contains('traceback')) {
      return 'Your purchase could not be completed. Please try another plan or contact HYELL support.';
    }

    // Avoid exposing unrecognized backend/provider details.
    return fallback;
  }

  static Future<DataPurchaseResult> purchase({
    required String planId,
    required String phoneNumber,
    required String transactionPin,
    required String idempotencyKey,
    String? referralDealId,
  }) async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/providers/purchase'),
            headers: _headers(token),
            body: jsonEncode({
              'plan_id': planId,
              'phone_number': NigerianPhone.toLocalFormat(phoneNumber),
              'transaction_pin': transactionPin,
              'idempotency_key': idempotencyKey,
              if (referralDealId != null) 'referral_deal_id': referralDealId,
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
            fallback: 'Data purchase could not be submitted.',
          ),
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid purchase response received.');
      }

      return DataPurchaseResult.fromJson(decoded);
    } on TimeoutException {
      throw Exception(
        'The request timed out. Check your transaction history before retrying.',
      );
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned an invalid purchase response.');
    }
  }

  static String newIdempotencyKey() => _createIdempotencyKey();
}
