// services/connectivity_service.dart
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';

class ConnectivityService {
  static final Connectivity _connectivity = Connectivity();

  // Simple connectivity check - only checks for WiFi/mobile connection
  static Future<bool> isConnected() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();

      debugPrint('Connectivity result: $connectivityResult');

      final isConnected = connectivityResult.contains(ConnectivityResult.wifi) ||
          connectivityResult.contains(ConnectivityResult.mobile) ||
          connectivityResult.contains(ConnectivityResult.ethernet);

      debugPrint('Is connected: $isConnected');
      return isConnected;
    } catch (e) {
      debugPrint('Connectivity check error: $e');
      return false;
    }
  }

  // Stream to listen for connectivity changes
  static Stream<List<ConnectivityResult>> get connectivityStream {
    return _connectivity.onConnectivityChanged;
  }
}