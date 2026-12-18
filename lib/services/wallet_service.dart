import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/network/api_config.dart';
import 'auth_service.dart';

class WalletService {
  WalletService._();

  static Future<double> getBalance() async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to view your wallet.');
    }

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/wallet'),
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
        throw Exception('Could not load your wallet balance.');
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic> || data['balance'] == null) {
        throw Exception('Invalid wallet response from server.');
      }

      final balance = double.tryParse(data['balance'].toString());

      if (balance == null || !balance.isFinite) {
        throw Exception('Invalid wallet balance received.');
      }

      return balance;
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned an invalid wallet response.');
    } on TimeoutException {
      throw Exception(
        'Your balance is taking longer to load. Please try again.',
      );
    } on SocketException {
      throw Exception(
        'Unable to load your balance. Please check your internet connection.',
      );
    }
  }
}
