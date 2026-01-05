// subscription_model.dart
import 'package:flutter/foundation.dart';

class SubscriptionResponse {
  final int code;
  final SubscriptionData data;
  final String message;

  SubscriptionResponse({
    required this.code,
    required this.data,
    required this.message,
  });

  factory SubscriptionResponse.fromJson(Map<String, dynamic> json) {
    return SubscriptionResponse(
      code: json['code'] as int,
      data: SubscriptionData.fromJson(json['data'] as Map<String, dynamic>),
      message: json['message'] as String,
    );
  }

  @override
  String toString() => 'SubscriptionResponse(code: $code, data: $data, message: $message)';
}

class SubscriptionData {
  final String fullName;
  final String profileImage;
  final String points;
  final bool subscription;
  final String subscriptionType;
  final bool profileUpdate;
  final String role;
  final String type;

  SubscriptionData({
    required this.fullName,
    required this.profileImage,
    required this.points,
    required this.subscription,
    required this.subscriptionType,
    required this.profileUpdate,
    required this.role,
    required this.type,
  });

  factory SubscriptionData.fromJson(Map<String, dynamic> json) {
    return SubscriptionData(
      fullName: json['fullName'] as String,
      profileImage: json['profileImage'] as String,
      points: json['points'] as String,
      subscription: json['subscription'] as bool,
      subscriptionType: json['subscription_type'] as String,
      profileUpdate: json['profile_update'] as bool,
      role: json['role'] as String,
      type: json['type'] as String,
    );
  }

  @override
  String toString() {
    return 'SubscriptionData(subscription: $subscription, type: $type)';
  }
}