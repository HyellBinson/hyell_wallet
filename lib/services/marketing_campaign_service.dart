import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:hyell_wallet/core/network/api_config.dart';

class MarketingCampaign {
  final int? id;
  final String placement;
  final String mediaType;
  final String mediaUrl;
  final String destination;
  final int priority;

  const MarketingCampaign({
    this.id,
    required this.placement,
    required this.mediaType,
    required this.mediaUrl,
    required this.destination,
    this.priority = 0,
  });

  factory MarketingCampaign.fromJson(Map<String, dynamic> json) {
    return MarketingCampaign(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}'),
      placement: json['placement']?.toString() ?? '',
      mediaType: json['media_type']?.toString().toLowerCase() ?? 'image',
      mediaUrl: json['media_url']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      priority: int.tryParse('${json['priority'] ?? 0}') ?? 0,
    );
  }
}

class MarketingCampaignService {
  static Future<MarketingCampaign?> getActiveCampaign(String placement) async {
    try {
      final baseUrl = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');

      final response = await http
          .get(Uri.parse('$baseUrl/marketing-campaigns/active/$placement'))
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);

      if (decoded == null) return null;

      // Support either a single campaign or a list.
      if (decoded is List) {
        if (decoded.isEmpty) return null;

        final campaigns = decoded
            .whereType<Map<String, dynamic>>()
            .map(MarketingCampaign.fromJson)
            .where((campaign) => campaign.mediaUrl.isNotEmpty)
            .toList();

        if (campaigns.isEmpty) return null;

        campaigns.sort((a, b) => b.priority.compareTo(a.priority));
        return campaigns.first;
      }

      if (decoded is Map<String, dynamic>) {
        // Also support wrapped responses.
        final items = decoded['items'] ?? decoded['campaigns'];

        if (items is List && items.isNotEmpty) {
          final campaigns = items
              .whereType<Map<String, dynamic>>()
              .map(MarketingCampaign.fromJson)
              .where((campaign) => campaign.mediaUrl.isNotEmpty)
              .toList();

          if (campaigns.isEmpty) return null;

          campaigns.sort((a, b) => b.priority.compareTo(a.priority));
          return campaigns.first;
        }

        final campaign = MarketingCampaign.fromJson(decoded);

        if (campaign.mediaUrl.isEmpty) return null;

        return campaign;
      }

      return null;
    } catch (_) {
      return null;
    }
  }
}
