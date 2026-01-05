import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class ShareTrackingHelper {
  static Future<String> getDeviceType() async {
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await deviceInfo.androidInfo;
        final model = androidInfo.model.toLowerCase();
        if (model.contains('tablet')) return 'Tablet';
        return 'Mobile';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await deviceInfo.iosInfo;
        final model = iosInfo.model.toLowerCase();
        if (model.contains('ipad')) return 'Tablet';
        return 'Mobile';
      }
      return 'Mobile'; // Default to mobile for other platforms
    } catch (e) {
      return 'Unknown';
    }
  }

  static String getPlatformType() {
    if (defaultTargetPlatform == TargetPlatform.android) return 'android';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ios';
    return 'mobile'; // Default for other platforms
  }
}