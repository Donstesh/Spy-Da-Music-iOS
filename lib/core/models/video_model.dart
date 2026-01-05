class Video {
  final int id;
  final String name;
  final String videoUrl;
  final bool isThirdParty;

  Video({
    required this.id,
    required this.name,
    required this.videoUrl,
    required this.isThirdParty,
  });

  factory Video.fromJson(Map<String, dynamic> json) {
    return Video(
      id: json['id'],
      name: json['name'],
      videoUrl: json['video'],
      isThirdParty: json['is_thirdparty'] == 1,
    );
  }
}