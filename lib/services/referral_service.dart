import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/network/api_config.dart';
import 'auth_service.dart';

class ReferralCampaign {
  final String id;
  final String name;
  final String headline;
  final String description;
  final String imageUrl;
  final String ctaText;
  final String ctaUrl;
  final bool showOnDashboard;
  final String dashboardDestination;

  const ReferralCampaign({
    required this.id,
    required this.name,
    required this.headline,
    required this.description,
    required this.imageUrl,
    required this.ctaText,
    required this.ctaUrl,
    this.showOnDashboard = false,
    this.dashboardDestination = 'none',
  });

  static String _readString(
    Map<String, dynamic> json,
    List<String> keys, {
    String fallback = '',
  }) {
    for (final key in keys) {
      final value = json[key];

      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return fallback;
  }

  factory ReferralCampaign.fromJson(Map<String, dynamic> json) {
    final rawImageUrl = _readString(json, [
      'image_url',
      'imageUrl',
      'poster_url',
      'poster_image',
      'image',
    ]);

    return ReferralCampaign(
      id: _readString(json, ['id', '_id']),
      name: _readString(json, ['name', 'campaign_name']),
      headline: _readString(json, ['headline', 'title']),
      description: _readString(json, ['description']),
      imageUrl: ReferralService.resolveImageUrl(rawImageUrl),
      ctaText: _readString(json, [
        'cta_text',
        'ctaText',
      ], fallback: 'Learn More'),
      ctaUrl: _readString(json, ['cta_url', 'ctaUrl']),
      showOnDashboard:
          json['show_on_dashboard'] == true || json['showOnDashboard'] == true,

      dashboardDestination: _readString(json, [
        'dashboard_destination',
        'dashboardDestination',
      ], fallback: 'none'),
    );
  }
}

class ReferralService {
  ReferralService._();

  static Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  static Future<String> _getToken() async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    return token;
  }

  // Converts a relative campaign image path into an absolute URL.
  static String resolveImageUrl(String rawUrl) {
    final value = rawUrl.trim();

    if (value.isEmpty) return '';

    final uri = Uri.tryParse(value);

    if (uri == null) {
      debugPrint('HYELL: Invalid campaign image URL: $value');
      return '';
    }

    if (uri.hasScheme) {
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        debugPrint('HYELL: Unsupported campaign image scheme: $value');
        return '';
      }

      return uri.toString();
    }

    final baseUri = Uri.tryParse(ApiConfig.baseUrl);

    if (baseUri == null || !baseUri.hasAuthority) {
      debugPrint('HYELL: Invalid API base URL: ${ApiConfig.baseUrl}');
      return '';
    }

    final resolved = baseUri.resolveUri(uri);

    debugPrint('HYELL: Resolved campaign image: $resolved');

    return resolved.toString();
  }

  // Public active campaign.
  static Future<ReferralCampaign?> getActiveCampaign() async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/referrals/campaign'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(ApiConfig.requestTimeout);

      debugPrint('HYELL CAMPAIGN STATUS: ${response.statusCode}');
      debugPrint('HYELL CAMPAIGN RESPONSE: ${response.body}');

      if (response.statusCode != 200) {
        throw Exception(
          'Could not load the referral campaign '
          '(HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid campaign response.');
      }

      final dynamic campaign = decoded['campaign'];

      if (campaign == null) {
        debugPrint('HYELL: No active referral campaign.');
        return null;
      }

      if (campaign is! Map) {
        throw const FormatException('Invalid campaign information.');
      }

      final result = ReferralCampaign.fromJson(
        Map<String, dynamic>.from(campaign),
      );

      debugPrint('HYELL CAMPAIGN NAME: ${result.name}');
      debugPrint('HYELL CAMPAIGN IMAGE URL: ${result.imageUrl}');
      debugPrint('HYELL CAMPAIGN DASHBOARD POPUP: ${result.showOnDashboard}');

      return result;
    } on TimeoutException {
      throw Exception('Loading the referral campaign timed out.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned an invalid campaign response.');
    }
  }

  // Authenticated referral summary.
  static Future<Map<String, dynamic>> getSummary() async {
    final token = await _getToken();

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/referrals/summary'),
            headers: _headers(token),
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode == 401) {
        throw Exception('Your session has expired. Please log in again.');
      }

      final decoded = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final detail = decoded is Map ? decoded['detail'] : null;

        throw Exception(
          detail is String ? detail : 'Could not load referral summary.',
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid referral summary received.');
      }

      return decoded;
    } on TimeoutException {
      throw Exception('Loading referral summary timed out.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned an invalid referral summary.');
    }
  }

  // Authenticated referral deals.
  static Future<List<Map<String, dynamic>>> getDeals() async {
    final token = await _getToken();

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/referrals/deals'),
            headers: _headers(token),
          )
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode == 401) {
        throw Exception('Your session has expired. Please log in again.');
      }

      final decoded = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final detail = decoded is Map ? decoded['detail'] : null;

        throw Exception(
          detail is String ? detail : 'Could not load referral deals.',
        );
      }

      final dynamic items;

      if (decoded is List) {
        items = decoded;
      } else if (decoded is Map) {
        items = decoded['deals'] ?? decoded['items'] ?? [];
      } else {
        throw const FormatException('Invalid referral deals received.');
      }

      if (items is! List) {
        throw const FormatException('Invalid referral deals received.');
      }

      return items
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } on TimeoutException {
      throw Exception('Loading referral deals timed out.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on FormatException {
      throw Exception('The server returned invalid referral deals.');
    }
  }
}
