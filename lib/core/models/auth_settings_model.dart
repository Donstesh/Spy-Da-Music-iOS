class AuthSettings {
  final bool registrationEnabled;
  final String registrationMessage;

  AuthSettings({
    required this.registrationEnabled,
    required this.registrationMessage,
  });

  factory AuthSettings.fromJson(Map<String, dynamic> json) {
    return AuthSettings(
      // Convert 0/1 to boolean
      registrationEnabled: json['is_register_allow'] == 1,
      registrationMessage: json['register_allow_message'] as String? ?? '',
    );
  }
}