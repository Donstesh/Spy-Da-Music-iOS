import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin notificationsPlugin =
  FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
    InitializationSettings(android: initializationSettingsAndroid);

    await notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // This will be handled by the player controller
      },
    );

    await _createNotificationChannel();
  }

  static Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'music_channel', // id
      'Music Controls', // title
      description: 'Music playback controls',
      importance: Importance.max, // Changed to max for reliability
      enableVibration: false,
      playSound: false,
      showBadge: true, // Changed to true
      sound: null,
    );

    // First delete existing channel if it exists
    await notificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.deleteNotificationChannel('music_channel');

    // Then create new channel
    await notificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  static Future<void> showSilentMusicNotification({
    required String title,
    required String artist,
    required bool isPlaying,
  }) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'music_channel',
      'Music Controls',
      channelDescription: 'Music playback controls',
      importance: Importance.max,
      priority: Priority.low, // Critical for silent update
      visibility: NotificationVisibility.public,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
      silent: true,
      enableVibration: false,
      playSound: false,
      styleInformation: const MediaStyleInformation(),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction('prev', 'Previous'),
        AndroidNotificationAction(
          isPlaying ? 'pause' : 'play',
          isPlaying ? 'Pause' : 'Play',
        ),
        const AndroidNotificationAction('next', 'Next'),
        const AndroidNotificationAction('close', 'Close'),
      ],
    );

    await notificationsPlugin.show(
      0, // Same ID as current notification
      title,
      artist,
      NotificationDetails(android: androidDetails),
    );
  }

  static Future<void> showMusicNotification({
    required String title,
    required String artist,
    required bool isPlaying,
    String? imageUrl,
  }) async {
    // Create a large icon bitmap if imageUrl is provided
    String? largeIconPath;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final response = await http.get(Uri.parse(imageUrl));
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/cover.jpg');
        await file.writeAsBytes(response.bodyBytes);
        largeIconPath = file.path;
      } catch (e) {
      }
    }

    final AndroidNotificationDetails androidPlatformChannelSpecifics =
    AndroidNotificationDetails(
      'music_channel',
      'Music Controls',
      channelDescription: 'Music playback controls',
      importance: Importance.low,
      priority: Priority.low,
      visibility: NotificationVisibility.public,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
      largeIcon: largeIconPath != null ? FilePathAndroidBitmap(largeIconPath) : null,
      styleInformation: const MediaStyleInformation(),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction('prev', 'Previous',
            showsUserInterface: false, cancelNotification: false),
        AndroidNotificationAction(
          isPlaying ? 'pause' : 'play',
          isPlaying ? 'Pause' : 'Play',
          showsUserInterface: false,
          cancelNotification: false,
        ),
        const AndroidNotificationAction('next', 'Next',
            showsUserInterface: false, cancelNotification: false),
        const AndroidNotificationAction('close', 'Close',
            showsUserInterface: false, cancelNotification: true),
      ],
    );

    final NotificationDetails platformChannelSpecifics =
    NotificationDetails(android: androidPlatformChannelSpecifics);

    await notificationsPlugin.show(
      0, // Same ID to update existing notification
      title,
      artist,
      platformChannelSpecifics,
      payload: 'music_controls',
    );
  }

  static Future<bool> checkNotificationPermission() async {
    return await Permission.notification.isGranted;
  }

  static Future<bool> requestNotificationPermission() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  static Future<void> cancelAll() async {
    await notificationsPlugin.cancelAll();
  }
}