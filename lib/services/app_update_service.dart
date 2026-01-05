import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import '../core/widgets/update_dialog.dart';

class AppUpdateService {
  static Future<void> checkForUpdate({BuildContext? context}) async {
    try {
      final info = await InAppUpdate.checkForUpdate();

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        if (info.immediateUpdateAllowed) {
          if (context != null && context.mounted) {
            _showImmediateUpdateDialog(context);
          } else {
            await _performImmediateUpdate();
          }
        } else if (info.flexibleUpdateAllowed && context != null && context.mounted) {
          _showFlexibleUpdateDialog(context);
        } else {
          await _performImmediateUpdate();
        }
      } else {
        print('No update available. Update availability: ${info.updateAvailability}');
      }
    } catch (e) {
      print('Error checking for update: $e');
    }
  }

  static void _showImmediateUpdateDialog(BuildContext context) {
    UpdateDialog.show(
      context: context,
      isImmediate: true,
      onUpdate: () {
        Navigator.of(context).pop();
        _performImmediateUpdate();
      },
      onLater: () {
        // For immediate updates, don't allow "later" - force update
        Navigator.of(context).pop();
        _performImmediateUpdate();
      },
    );
  }

  static void _showFlexibleUpdateDialog(BuildContext context) {
    UpdateDialog.show(
      context: context,
      isImmediate: false,
      onUpdate: () {
        Navigator.of(context).pop();
        _performFlexibleUpdate();
      },
      onLater: () {
        Navigator.of(context).pop();
      },
    );
  }

  static Future<void> _performImmediateUpdate() async {
    try {
      final result = await InAppUpdate.performImmediateUpdate();
      _handleUpdateResult(result);
    } catch (e) {
      print('Immediate update error: $e');
    }
  }

  static Future<void> _performFlexibleUpdate() async {
    try {
      final result = await InAppUpdate.startFlexibleUpdate();

      if (result == AppUpdateResult.success) {
        // Complete the flexible update
        await InAppUpdate.completeFlexibleUpdate();
        print('Flexible update completed successfully');
      } else {
        _handleUpdateResult(result);
      }
    } catch (e) {
      print('Flexible update error: $e');
    }
  }

  static void _handleUpdateResult(AppUpdateResult result) {
    switch (result) {
      case AppUpdateResult.success:
        print('Update successful');
        break;
      case AppUpdateResult.userDeniedUpdate:
        print('User denied update');
        break;
      case AppUpdateResult.inAppUpdateFailed:
        print('In-app update failed');
        break;
      default:
        print('Unknown update result: $result');
        break;
    }
  }
}