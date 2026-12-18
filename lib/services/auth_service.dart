import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../core/network/api_config.dart';
import '../core/utils/nigerian_phone.dart';

class AuthService {
  AuthService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _tokenKey = 'hyell_access_token';
  static const String _biometricEnabledKey = 'hyell_biometric_enabled';

  static Uri _uri(String path) {
    return Uri.parse('${ApiConfig.baseUrl}$path');
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await http
          .post(
            _uri(path),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.requestTimeout);

      final dynamic decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      final Map<String, dynamic> data = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = data['detail'];

        throw Exception(
          detail is String
              ? detail
              : 'Request failed (${response.statusCode}).',
        );
      }

      return data;
    } on FormatException {
      throw Exception('The server returned an invalid response.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on TimeoutException {
      throw Exception(
        'Connection is taking longer than expected. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw Exception(
        'Unable to connect to HYELL. Please check your internet connection and try again.',
      );
    }
  }

  static Future<Map<String, dynamic>> register({
    required String phone,
    required String loginPin,
    required bool termsAccepted,
    required String termsVersion,
    String? referralCode,
  }) {
    final username = referralCode?.trim();

    return _post('/auth/register', {
      'phone': NigerianPhone.toLocalFormat(phone),
      'login_pin': loginPin,
      'terms_accepted': termsAccepted,
      'terms_version': termsVersion,
      'referral_code': (username == null || username.isEmpty)
          ? null
          : 'HYELL-${username.toUpperCase()}',
    });
  }

  static Future<Map<String, dynamic>> verifyRegistration({
    required String phone,
    required String otp,
  }) {
    return _post('/auth/register/verify', {'phone': phone.trim(), 'otp': otp});
  }

  // ==========================================
  // LOGIN
  // ==========================================

  static Future<Map<String, dynamic>> login({
    required String phone,
    required String loginPin,
  }) async {
    final data = await _post('/auth/login', {
      'phone': NigerianPhone.toLocalFormat(phone),
      'login_pin': loginPin,
    });

    final token = data['access_token'];

    if (token is! String || token.isEmpty) {
      throw Exception('The server did not return an access token.');
    }

    await _storage.write(key: _tokenKey, value: token);

    // Push registration is optional and must never block login.
    await registerCurrentPushDevice();

    return data;
  }

  static Future<String?> getAccessToken() {
    return _storage.read(key: _tokenKey);
  }

  // ==========================================
  // PUSH NOTIFICATION DEVICE REGISTRATION
  // ==========================================

  static Future<void> registerCurrentPushDevice() async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        return;
      }

      await registerPushDeviceToken(fcmToken);
    } catch (_) {
      // Push registration must never interrupt authentication.
    }
  }

  static Future<void> registerPushDeviceToken(String fcmToken) async {
    try {
      final accessToken = await getAccessToken();

      if (accessToken == null || accessToken.isEmpty) {
        return;
      }

      await http
          .post(
            _uri('/notifications/devices/register'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode({'token': fcmToken, 'platform': 'android'}),
          )
          .timeout(ApiConfig.requestTimeout);
    } catch (_) {
      // Never let push registration affect wallet operations.
    }
  }

  static Future<void> _unregisterPushDevice() async {
    try {
      final accessToken = await getAccessToken();

      if (accessToken == null || accessToken.isEmpty) {
        return;
      }

      final fcmToken = await FirebaseMessaging.instance.getToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        return;
      }

      await http
          .delete(
            _uri('/notifications/devices/unregister'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode({'token': fcmToken, 'platform': 'android'}),
          )
          .timeout(ApiConfig.requestTimeout);
    } catch (_) {
      // Logout must continue even if the server is unreachable.
    }
  }

  // ==========================================
  // CURRENT USER
  // ==========================================

  static Future<Map<String, dynamic>> getMe() async {
    final token = await getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    final response = await http
        .get(
          _uri('/auth/me'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(ApiConfig.requestTimeout);

    final dynamic decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body);

    final Map<String, dynamic> data = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401) {
        await logout();

        throw Exception('Your session has expired. Please log in again.');
      }

      final detail = data['detail'];

      throw Exception(
        detail is String ? detail : 'Could not load your profile.',
      );
    }

    return data;
  }

  // ==========================================
  // BIOMETRIC SETTINGS
  // ==========================================

  static Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _biometricEnabledKey);

    return value == 'true';
  }

  static Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricEnabledKey, value: enabled.toString());
  }

  // ==========================================
  // PROFILE COMPLETION AND EMAIL VERIFICATION
  // ==========================================

  static Future<Map<String, dynamic>> completeProfile({
    required String username,
    required String email,
  }) {
    return _authenticatedPost('/auth/profile/complete', {
      'username': username.trim().toLowerCase(),
      'email': email.trim().toLowerCase(),
    });
  }

  static Future<Map<String, dynamic>> resendEmailVerification() {
    return _authenticatedPost('/auth/email/resend', {});
  }

  static Future<Map<String, dynamic>> verifyEmail({required String otp}) {
    return _authenticatedPost('/auth/email/verify', {'otp': otp.trim()});
  }

  // ==========================================
  // AUTHENTICATED POST REQUEST
  // ==========================================

  static Future<Map<String, dynamic>> _authenticatedPost(
    String path,
    Map<String, dynamic> body,
  ) async {
    final token = await getAccessToken();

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

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = data['detail'];

        throw Exception(
          detail is String
              ? detail
              : 'Request failed (${response.statusCode}).',
        );
      }

      return data;
    } on FormatException {
      throw Exception('The server returned an invalid response.');
    } on http.ClientException {
      throw Exception('Could not connect to HYELL. Check your connection.');
    } on TimeoutException {
      throw Exception(
        'Connection is taking longer than expected. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw Exception(
        'Unable to connect to HYELL. Please check your internet connection and try again.',
      );
    }
  }

  // ==========================================
  // TRANSACTION PIN STATUS
  // ==========================================

  static Future<bool> hasTransactionPin() async {
    final token = await getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to continue.');
    }

    final response = await http
        .get(
          _uri('/auth/transaction-pin/status'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(ApiConfig.requestTimeout);

    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body);

    final data = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = data['detail'];

      throw Exception(
        detail is String ? detail : 'Could not check transaction PIN status.',
      );
    }

    return data['has_transaction_pin'] == true;
  }

  // ==========================================

  // ==========================================
  // TRANSACTION PIN SETUP - NO SMS OTP
  // ==========================================

  static Future<void> setupTransactionPin({
    required String loginPin,
    required String transactionPin,
  }) async {
    await _authenticatedPost('/auth/transaction-pin/setup', {
      'login_pin': loginPin,
      'transaction_pin': transactionPin,
    });
  }

  static Future<void> verifyTransactionPinSetup({
    required String otp,
    required String transactionPin,
  }) async {
    await _authenticatedPost('/auth/transaction-pin/verify', {
      'otp': otp,
      'transaction_pin': transactionPin,
    });
  }

  // ==========================================
  // CHANGE LOGIN PIN - EMAIL OTP
  // ==========================================

  static Future<void> requestLoginPinChangeOtp({
    required String currentPin,
  }) async {
    await _authenticatedPost('/auth/login-pin/change/request', {
      'current_login_pin': currentPin,
    });
  }

  static Future<void> verifyLoginPinChange({
    required String currentPin,
    required String newPin,
    required String otp,
  }) async {
    await _authenticatedPost('/auth/login-pin/change/verify', {
      'current_login_pin': currentPin,
      'new_login_pin': newPin,
      'otp': otp,
    });
  }

  // ==========================================
  // FORGOT LOGIN PIN - EMAIL OTP RECOVERY
  // ==========================================

  static Future<void> requestLoginPinRecoveryOtp({
    required String phone,
  }) async {
    await _post('/auth/login-pin/recovery/request', {
      'phone': NigerianPhone.toLocalFormat(phone),
    });
  }

  static Future<void> recoverLoginPin({
    required String phone,
    required String otp,
    required String newPin,
  }) async {
    await _post('/auth/login-pin/recovery/verify', {
      'phone': NigerianPhone.toLocalFormat(phone),
      'otp': otp.trim(),
      'new_login_pin': newPin,
    });
  }

  // ==========================================
  // CHANGE TRANSACTION PIN - EMAIL OTP
  // ==========================================

  static Future<void> requestTransactionPinChangeOtp({
    required String currentPin,
  }) async {
    await _authenticatedPost('/auth/transaction-pin/change/request', {
      'current_transaction_pin': currentPin,
    });
  }

  static Future<void> verifyTransactionPinChange({
    required String currentPin,
    required String newPin,
    required String otp,
  }) async {
    await _authenticatedPost('/auth/transaction-pin/change/verify', {
      'current_transaction_pin': currentPin,
      'new_transaction_pin': newPin,
      'otp': otp,
    });
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  static Future<void> logout() async {
    await _unregisterPushDevice();

    // Remove the saved session and disable biometric login.
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _biometricEnabledKey);
  }
}
