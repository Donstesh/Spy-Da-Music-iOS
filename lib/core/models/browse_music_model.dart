import 'song_model.dart';

class BrowseMusic {
  final int id;
  final String name;
  final String slug;
  final String image;
  final String? icon;
  final String? video;
  final DateTime? createdAt;

  BrowseMusic({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
    this.icon,
    this.video,
    this.createdAt,
  });

  factory BrowseMusic.fromJson(Map<String, dynamic> json) {
    DateTime? parseCreatedAt(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.parse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    return BrowseMusic(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
      icon: json['icon'],
      video: json['video'],
      createdAt: parseCreatedAt(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'image': image,
      'icon': icon,
      'video': video,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

class BrowseMusicDetail {
  final BrowseMusic category;
  final List<Song> music;
  final DateTime? createdAt;

  BrowseMusicDetail({
    required this.category,
    required this.music,
    this.createdAt,
  });

  factory BrowseMusicDetail.fromJson(Map<String, dynamic> json) {
    DateTime? parseCreatedAt(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.parse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    final categoryData = json['category'] ?? {};

    // Handle different music data structures
    List<dynamic> musicData = [];
    if (json['music'] is Map) {
      musicData = json['music']['data'] ?? [];
    } else if (json['music'] is List) {
      musicData = json['music'];
    } else if (json['tracks'] is List) {
      musicData = json['tracks'];
    }

    return BrowseMusicDetail(
      category: BrowseMusic.fromJson(categoryData),
      music: (musicData as List).map<Song>((track) {
        return Song.fromJson(track);
      }).toList(),
      createdAt: parseCreatedAt(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category': category.toJson(),
      'music': {
        'data': music.map((song) => song.toJson()).toList(),
      },
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

// Additional helper classes for API responses
class BrowseMusicResponse {
  final bool success;
  final String message;
  final List<BrowseMusic> data;
  final DateTime? createdAt;

  BrowseMusicResponse({
    required this.success,
    required this.message,
    required this.data,
    this.createdAt,
  });

  factory BrowseMusicResponse.fromJson(Map<String, dynamic> json) {
    DateTime? parseCreatedAt(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.parse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    final dataList = json['data'] ?? [];
    return BrowseMusicResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: (dataList as List).map<BrowseMusic>((item) {
        return BrowseMusic.fromJson(item);
      }).toList(),
      createdAt: parseCreatedAt(json['created_at']),
    );
  }
}

class BrowseMusicDetailResponse {
  final bool success;
  final String message;
  final BrowseMusicDetail data;
  final DateTime? createdAt;

  BrowseMusicDetailResponse({
    required this.success,
    required this.message,
    required this.data,
    this.createdAt,
  });

  factory BrowseMusicDetailResponse.fromJson(Map<String, dynamic> json) {
    DateTime? parseCreatedAt(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.parse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    return BrowseMusicDetailResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: BrowseMusicDetail.fromJson(json['data'] ?? {}),
      createdAt: parseCreatedAt(json['created_at']),
    );
  }
}