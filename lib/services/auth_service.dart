import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => 'AuthException: $message';
}

class AuthService {
  // Storage keys
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'auth_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userDataKey = 'user_data';

  // Get audio headers
  static Future<Map<String, String>> getAudioHeaders() async {
    final token = await getToken();
    return {
      'Accept': 'audio/*',
      if (token != null) 'Authorization': 'Bearer $token',
      'User-Agent': 'SpyDaMusic/1.0',
    };
  }

  // Token management ----------------------------------------------------------

  /// Saves all authentication data securely (without expiry)
  static Future<void> saveAuthData({
    required String token,
    required String refreshToken,
    required Map<String, dynamic> userData,
  }) async {
    try {
      await Future.wait([
        _storage.write(key: _tokenKey, value: token),
        _storage.write(key: _refreshTokenKey, value: refreshToken),
        _storage.write(key: _userDataKey, value: jsonEncode(userData)),
      ]);
    } catch (e) {
      throw AuthException('Failed to save authentication data: ${e.toString()}');
    }
  }

  /// Get token without any expiry checks
  static Future<String?> getToken() async {
    try {
      return await _storage.read(key: _tokenKey);
    } catch (e) {
      throw AuthException('Failed to retrieve token: ${e.toString()}');
    }
  }

  /// Retrieves refresh token
  static Future<String?> getRefreshToken() async {
    try {
      return await _storage.read(key: _refreshTokenKey);
    } catch (e) {
      throw AuthException('Failed to retrieve refresh token: ${e.toString()}');
    }
  }

  /// Retrieves token (always valid since we removed expiry)
  static Future<String?> getValidToken() async {
    try {
      // Simply return the token - no expiry checks
      return await getToken();
    } catch (e) {
      throw AuthException('Failed to retrieve valid token: ${e.toString()}');
    }
  }

  // User data management ------------------------------------------------------

  /// Retrieves user data
  static Future<Map<String, dynamic>?> getUserData() async {
    try {
      final userDataString = await _storage.read(key: _userDataKey);
      return userDataString != null
          ? jsonDecode(userDataString) as Map<String, dynamic>
          : null;
    } catch (e) {
      throw AuthException('Failed to retrieve user data: ${e.toString()}');
    }
  }

  // Authentication status -----------------------------------------------------

  /// Checks if user is authenticated (has any token)
  static Future<bool> isAuthenticated() async {
    try {
      // Simply check if token exists - no expiry validation
      final token = await getToken();
      return token != null && token.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Clears all authentication data
  static Future<void> clearAuthData() async {
    try {
      await Future.wait([
        _storage.delete(key: _tokenKey),
        _storage.delete(key: _refreshTokenKey),
        _storage.delete(key: _userDataKey),
      ]);
    } catch (e) {
      throw AuthException('Failed to clear authentication data: ${e.toString()}');
    }
  }

  // Token utilities ----------------------------------------------------------

  /// Always returns false - tokens never expire in this implementation
  static Future<bool> isTokenExpired() async {
    return false;
  }

  /// Update user data without affecting tokens
  static Future<void> updateUserData(Map<String, dynamic> newUserData) async {
    try {
      await _storage.write(key: _userDataKey, value: jsonEncode(newUserData));
    } catch (e) {
      throw AuthException('Failed to update user data: ${e.toString()}');
    }
  }

  /// Check if we have both token and user data
  static Future<bool> hasCompleteAuthData() async {
    try {
      final token = await getToken();
      final userData = await getUserData();
      return token != null && token.isNotEmpty && userData != null;
    } catch (_) {
      return false;
    }
  }
}