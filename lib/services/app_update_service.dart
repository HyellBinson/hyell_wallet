import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../core/network/api_config.dart';

class AppUpdateInfo {
  final bool updateAvailable;
  final bool forceUpdate;
  final String currentVersion;
  final int currentBuild;
  final String latestVersion;
  final int latestBuildNumber;
  final int minimumSupportedBuild;
  final String title;
  final String message;
  final String? releaseNotes;
  final String downloadUrl;
  final String updateMode;
  final DateTime? enforceAfter;

  const AppUpdateInfo({
    required this.updateAvailable,
    required this.forceUpdate,
    required this.currentVersion,
    required this.currentBuild,
    required this.latestVersion,
    required this.latestBuildNumber,
    required this.minimumSupportedBuild,
    required this.title,
    required this.message,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.updateMode,
    required this.enforceAfter,
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    return AppUpdateInfo(
      updateAvailable: json['update_available'] == true,
      forceUpdate: json['force_update'] == true,
      currentVersion: json['current_version']?.toString() ?? '',
      currentBuild: int.tryParse(json['current_build']?.toString() ?? '') ?? 1,
      latestVersion: json['latest_version']?.toString() ?? '',
      latestBuildNumber:
          int.tryParse(json['latest_build_number']?.toString() ?? '') ?? 1,
      minimumSupportedBuild:
          int.tryParse(json['minimum_supported_build']?.toString() ?? '') ?? 1,
      title: json['title']?.toString() ?? 'A new HYELL update is available',
      message:
          json['message']?.toString() ??
          'Update HYELL Wallet to enjoy the latest improvements.',
      releaseNotes: json['release_notes']?.toString(),
      downloadUrl: json['download_url']?.toString() ?? '',
      updateMode: json['update_mode']?.toString() ?? 'optional',
      enforceAfter: json['enforce_after'] != null
          ? DateTime.tryParse(json['enforce_after'].toString())
          : null,
    );
  }
}

class AppUpdateService {
  AppUpdateService._();

  static Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final platform = switch (defaultTargetPlatform) {
        TargetPlatform.android => 'android',
        TargetPlatform.iOS => 'ios',
        _ => null,
      };

      // HYELL Wallet currently targets Android and iOS.
      if (platform == null) return null;

      final packageInfo = await PackageInfo.fromPlatform();

      final buildNumber = int.tryParse(packageInfo.buildNumber) ?? 1;

      final baseUrl = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');

      final uri = Uri.parse('$baseUrl/app-updates/check').replace(
        queryParameters: {
          'platform': platform,
          'current_version': packageInfo.version,
          'current_build': buildNumber.toString(),
        },
      );

      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        debugPrint('HYELL App Update: Server returned ${response.statusCode}');
        return null;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        debugPrint('HYELL App Update: Invalid server response.');
        return null;
      }

      final result = AppUpdateInfo.fromJson(decoded);

      // Do not display an update without a usable download URL.
      if (result.updateAvailable && result.downloadUrl.isEmpty) {
        debugPrint(
          'HYELL App Update: Update is available but no download URL was returned.',
        );
        return null;
      }

      return result;
    } catch (error, stackTrace) {
      // Update checks must never prevent normal app startup
      // when the backend is unavailable.
      debugPrint('HYELL App Update check failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }
}
