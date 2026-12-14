import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_config.dart';
import '../models/dynamic_ui_config.dart';

class DynamicUIService {
  DynamicUIService._();

  static const String _cacheKey = 'hyell_dynamic_ui_config_v1';

  static Future<DynamicUIConfig?> loadConfig() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/dynamic-ui/config');

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Dynamic UI request failed (${response.statusCode}).');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid Dynamic UI server response.');
      }

      // Validate before caching.
      final config = DynamicUIConfig.fromEnvelope(decoded);

      final preferences = await SharedPreferences.getInstance();

      await preferences.setString(_cacheKey, jsonEncode(decoded));

      return config;
    } catch (_) {
      // If the server is unavailable, use the last valid config.
      return _loadCachedConfig();
    }
  }

  static Future<DynamicUIConfig?> _loadCachedConfig() async {
    try {
      final preferences = await SharedPreferences.getInstance();

      final cached = preferences.getString(_cacheKey);

      if (cached == null || cached.isEmpty) {
        return null;
      }

      final decoded = jsonDecode(cached);

      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      return DynamicUIConfig.fromEnvelope(decoded);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearCache() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_cacheKey);
  }
}
