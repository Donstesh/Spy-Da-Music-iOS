import 'package:flutter/cupertino.dart';

class UserProfileData {
  final Data data;

  UserProfileData({required this.data});

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    return UserProfileData(
      data: Data.fromJson(json['data'] as Map<String, dynamic>),
    );
  }
}

class Data {
  final User user;
  final String? headerImage;

  Data({required this.user, this.headerImage});

  factory Data.fromJson(Map<String, dynamic> json) {
    return Data(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      headerImage: json['header_image'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': user.toJson(),
      'header_image': headerImage,
    };
  }
}

class User {
  final int id;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String subscription;
  final String listenerType;
  final int enabled;
  final String image;

  User({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    required this.subscription,
    required this.listenerType,
    this.enabled = 1,
    required this.image,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final rawImage = json['image']?.toString().trim();
    final imageUrl = _fixImageUrl(rawImage);

    return User(
      id: json['id'] as int? ?? 0,
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      subscription: json['subscription'] as String? ?? '',
      image: imageUrl ?? '',
      listenerType: json['listener_type'] as String? ?? 'Normal',
      enabled: json['enabled'] as int? ?? 1,
    );
  }

  static String? _fixImageUrl(String? rawImage) {
    if (rawImage == null || rawImage.isEmpty) return null;
    if (rawImage.startsWith('http://') || rawImage.startsWith('https://')) {
      return rawImage;
    }
    return 'https://spy-damusic.com/storage/$rawImage';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'email': email,
      'subscription': subscription,
      'image': image,
    };
  }

  static User get empty => User(
    id: 0,
    firstName: '',
    lastName: '',
    username: '',
    email: '',
    subscription: '',
    listenerType: 'Normal',
    enabled: 1,
    image: '',
  );
}

class LoginResponse {
  User? user;
  UserProfileData? profileData;
  String accessToken;
  String tokenType;

  LoginResponse({
    this.user,
    this.profileData,
    required this.accessToken,
    required this.tokenType,
  });

  User get effectiveUser {
    return profileData?.data.user ?? user ?? User.empty;
  }

  void updateLoginData({
    User? newUser,
    UserProfileData? newProfileData,
    required String newAccessToken,
    required String newTokenType,
  }) {
    user = newUser;
    profileData = newProfileData;
    accessToken = newAccessToken;
    tokenType = newTokenType;
  }

  void clear() {
    user = User.empty;
    profileData = null;
    accessToken = '';
    tokenType = 'Bearer';
  }

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    try {
      final data = json['data'] as Map<String, dynamic>;

      return LoginResponse(
        user: data['user'] != null ? User.fromJson(data['user']) : null,
        accessToken: data['access_token'] as String? ?? '',
        tokenType: data['token_type'] as String? ?? 'Bearer',
      );
    } catch (e) {
      debugPrint('Error parsing LoginResponse: $e');
      return LoginResponse(
        user: null,
        accessToken: '',
        tokenType: 'Bearer',
      );
    }
  }
}