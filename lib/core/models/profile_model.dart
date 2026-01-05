class ProfileResponse {
  final int code;
  final ProfileData data;
  final String message;

  ProfileResponse({
    required this.code,
    required this.data,
    required this.message,
  });

  factory ProfileResponse.fromJson(Map<String, dynamic> json) {
    return ProfileResponse(
      code: json['code'] ?? 0,
      data: ProfileData.fromJson(json['data'] ?? {}),
      message: json['message'] ?? '',
    );
  }
}

class ProfileData {
  final List<Country>? countries;
  final User user;
  final String? headerImage;
  final int? showPopup;

  ProfileData({
    this.countries,
    required this.user,
    this.headerImage,
    this.showPopup,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    return ProfileData(
      countries: json['countries'] != null
          ? (json['countries'] as List).map((i) => Country.fromJson(i)).toList()
          : null,
      user: User.fromJson(json['user'] ?? {}),
      headerImage: json['header_image'],
      showPopup: json['show_popup'],
    );
  }
}

class Country {
  final int id;
  final String code;
  final String name;

  Country({
    required this.id,
    required this.code,
    required this.name,
  });

  factory Country.fromJson(Map<String, dynamic> json) {
    return Country(
      id: json['id'],
      code: json['code'],
      name: json['name'],
    );
  }
}

class User {
  final int id;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String role;
  final String? subRole;
  final String listenerType;
  final String image;
  final String? emailVerifiedAt;
  final String? lastLoginAt;
  final int enabled;
  final String? deletedAt;
  final String createdAt;
  final String updatedAt;
  final String audioQuality;
  final String? stripeId;
  final String? pmType;
  final String? pmLastFour;
  final String? trialEndsAt;
  final String rewardPoints;
  final UserDetail detail;

  User({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    required this.role,
    this.subRole,
    required this.listenerType,
    required this.image,
    this.emailVerifiedAt,
    this.lastLoginAt,
    required this.enabled,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.audioQuality,
    this.stripeId,
    this.pmType,
    this.pmLastFour,
    this.trialEndsAt,
    required this.rewardPoints,
    required this.detail,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      subRole: json['sub_role'],
      listenerType: json['listener_type'] ?? '',
      image: json['image'] ?? '',
      emailVerifiedAt: json['email_verified_at'],
      lastLoginAt: json['last_login_at'],
      enabled: json['enabled'] ?? 0,
      deletedAt: json['deleted_at'],
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
      audioQuality: json['audio_quality'] ?? '',
      stripeId: json['stripe_id'],
      pmType: json['pm_type'],
      pmLastFour: json['pm_last_four'],
      trialEndsAt: json['trial_ends_at'],
      rewardPoints: json['reward_points'] ?? '0',
      detail: UserDetail.fromJson(json['detail'] ?? {}),
    );
  }
}

class UserDetail {
  final int id;
  final int userId;
  final String contactNo;
  final String address;
  final String city;
  final String state;
  final String zipcode;
  final String country;
  final String createdAt;
  final String updatedAt;
  final String gender;
  final String? dob;
  final String age;

  UserDetail({
    required this.id,
    required this.userId,
    required this.contactNo,
    required this.address,
    required this.city,
    required this.state,
    required this.zipcode,
    required this.country,
    required this.createdAt,
    required this.updatedAt,
    required this.gender,
    required this.dob,
    required this.age,
  });

  factory UserDetail.fromJson(Map<String, dynamic> json) {
    return UserDetail(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      contactNo: json['contact_no'] ?? '',
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      state: json['state'] ?? '',
      zipcode: json['zipcode'] ?? '',
      country: json['country']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      dob: json['dob']?.toString(),
      age: json['age']?.toString() ?? '',
    );
  }
}