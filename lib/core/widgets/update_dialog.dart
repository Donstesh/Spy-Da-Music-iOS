import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class UpdateDialog {
  static void show({
    required BuildContext context,
    required bool isImmediate,
    required Function() onUpdate,
    required Function() onLater,
  }) {
    showDialog(
      context: context,
      barrierDismissible: !isImmediate,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r), // Updated to .r
            side: BorderSide(
              color: isImmediate ? Colors.green : Colors.blue,
              width: 2.w, // Updated to .w
            ),
          ),
          title: Text(
            isImmediate ? 'Update Required' : 'New Update Available',
            style: TextStyle(
              color: isImmediate ? Colors.green: Colors.blue,
              fontWeight: FontWeight.bold,
              fontSize: 20.sp, // Updated to .sp
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isImmediate
                    ? 'A critical update is available. You must update to continue using Spy-da Music.'
                    : 'A new version of Spy-da Music is available with new features and bug fixes.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14.sp, // Updated to .sp
                ),
              ),
              SizedBox(height: 16.h), // Updated to .h
              Text(
                'What\'s new:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 16.sp, // Updated to .sp
                ),
              ),
              SizedBox(height: 8.h), // Updated to .h
              _buildFeatureItem('Bug fixes and performance improvements'),
              _buildFeatureItem('New features and enhancements'),
              _buildFeatureItem('Better user experience'),
            ],
          ),
          actions: [
            if (!isImmediate)
              TextButton(
                onPressed: onLater,
                child: Text(
                  'LATER',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14.sp, // Updated to .sp
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ElevatedButton(
              onPressed: onUpdate,
              style: ElevatedButton.styleFrom(
                backgroundColor: isImmediate ? Colors.red : Colors.blue,
                padding: EdgeInsets.symmetric(
                  horizontal: 24.w, // Updated to .w
                  vertical: 12.h, // Updated to .h
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r), // Updated to .r
                ),
              ),
              child: Text(
                isImmediate ? 'UPDATE NOW' : 'UPDATE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp, // Updated to .sp
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static Widget _buildFeatureItem(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h), // Updated to .h
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 2.h, right: 8.w), // Updated to .h and .w
            child: Icon(
              Icons.circle,
              size: 6.w, // Updated to .w
              color: Colors.blue,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14.sp, // Updated to .sp
              ),
            ),
          ),
        ],
      ),
    );
  }
}