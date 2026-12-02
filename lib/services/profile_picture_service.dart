import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/network/api_config.dart';
import 'auth_service.dart';

class ProfilePictureService {
  ProfilePictureService._();

  static Uri _uri(String path) {
    return Uri.parse('${ApiConfig.baseUrl}$path');
  }

  static Future<void> uploadPicture({
    required Uint8List imageBytes,
    required String filename,
  }) async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    final request = http.MultipartRequest('PUT', _uri('/auth/profile/picture'));

    request.headers['Authorization'] = 'Bearer $token';

    request.files.add(
      http.MultipartFile.fromBytes('file', imageBytes, filename: filename),
    );

    final streamedResponse = await request.send().timeout(
      ApiConfig.requestTimeout,
    );

    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Could not upload profile picture (${response.statusCode}).',
      );
    }
  }

  static Future<Uint8List?> getPicture() async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    final response = await http
        .get(
          _uri('/auth/profile/picture'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'image/*'},
        )
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode == 404) {
      return null;
    }

    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Could not load profile picture.');
    }

    return response.bodyBytes;
  }

  static Future<void> deletePicture() async {
    final token = await AuthService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    final response = await http
        .delete(
          _uri('/auth/profile/picture'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Could not delete profile picture.');
    }
  }
}
