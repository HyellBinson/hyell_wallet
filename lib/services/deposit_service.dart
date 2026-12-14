
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/network/api_config.dart';
import 'auth_service.dart';

class DepositService {
  DepositService._();

  static Uri _uri(String path) {
    return Uri.parse('${ApiConfig.baseUrl}$path');
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    try {
      final response = await http
          .post(
            _uri(path),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.requestTimeout);

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      final data = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};

      if (response.statusCode == 401) {
        await AuthService.logout();
        throw Exception('Your session has expired. Please log in again.');
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = data['detail'];
        throw Exception(
          detail is String
              ? detail
              : 'Payment request failed (${response.statusCode}).',
        );
      }

      return data;
    } on FormatException {
      throw Exception('The server returned an invalid response.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    }
  }

  static Future<Map<String, dynamic>> initialize({
    required String amount,
    required String email,
  }) {
    return _post('/payments/deposit/initialize', {
      'amount': amount,
      'email': email,
    });
  }

  static Future<Map<String, dynamic>> verify({
    required String reference,
  }) {
    return _post('/payments/deposit/verify', {
      'reference': reference,
    });
  }
}
