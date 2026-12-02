import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/network/api_config.dart';
import '../models/notification_model.dart';
import 'auth_service.dart';

class NotificationService {
  NotificationService._();

  static Uri _uri(String path) {
    return Uri.parse('${ApiConfig.baseUrl}$path');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static String _errorMessage(http.Response response) {
    try {
      final body = jsonDecode(response.body);

      if (body is Map && body['detail'] != null) {
        return body['detail'].toString();
      }
    } catch (_) {}

    switch (response.statusCode) {
      case 401:
        return 'Your session has expired. Please log in again.';
      case 403:
        return 'You are not allowed to perform this action.';
      case 404:
        return 'Notification not found.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  static Future<Map<String, dynamic>> getNotifications({
    int skip = 0,
    int limit = 30,
  }) async {
    final response = await http
        .get(
          _uri('/notifications?skip=$skip&limit=$limit'),
          headers: await _headers(),
        )
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    final notifications = (decoded['notifications'] as List)
        .map(
          (item) => HyellNotification.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();

    return {
      'notifications': notifications,
      'total': decoded['total'] as int? ?? 0,
      'unread_count': decoded['unread_count'] as int? ?? 0,
    };
  }

  static Future<int> getUnreadCount() async {
    final response = await http
        .get(_uri('/notifications/unread-count'), headers: await _headers())
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }

    final decoded = jsonDecode(response.body);

    return decoded['unread_count'] as int? ?? 0;
  }

  static Future<HyellNotification> markAsRead(String id) async {
    final response = await http
        .patch(_uri('/notifications/$id/read'), headers: await _headers())
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }

    return HyellNotification.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body)),
    );
  }

  static Future<void> markAllAsRead() async {
    final response = await http
        .patch(_uri('/notifications/read-all'), headers: await _headers())
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }
  }

  static Future<void> deleteNotification(String id) async {
    final response = await http
        .delete(_uri('/notifications/$id'), headers: await _headers())
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }
  }

  static Future<void> deleteAll() async {
    final response = await http
        .delete(_uri('/notifications'), headers: await _headers())
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }
  }
}
