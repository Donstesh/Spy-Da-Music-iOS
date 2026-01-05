class ShareLog {
  final int userId;
  final String platform;
  final String shareId;
  final String ipAddress;
  final String userAgent;
  final String device;
  final String browser;
  final int shareCount;
  final DateTime createdAt;

  ShareLog({
    required this.userId,
    required this.platform,
    required this.shareId,
    required this.ipAddress,
    required this.userAgent,
    required this.device,
    required this.browser,
    required this.shareCount,
    required this.createdAt,
  });

  factory ShareLog.fromJson(Map<String, dynamic> json) {
    return ShareLog(
      userId: json['user_id'],
      platform: json['platform'],
      shareId: json['share_id'],
      ipAddress: json['ip_address'],
      userAgent: json['user_agent'],
      device: json['device'],
      browser: json['browser'],
      shareCount: json['share_count'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}