import 'package:spyda_music/core/models/song_model.dart';

class Genre {
  final String id;
  final String name;
  final String slug;
  final String? image;
  final String? icon;
  final String? video;
  final String? description;
  final List<Song>? songs;
  final DateTime? createdAt; // Added DateTime field

  Genre({
    required this.id,
    required this.name,
    required this.slug,
    this.image,
    this.icon,
    this.video,
    this.description,
    this.songs,
    this.createdAt, // Added to constructor
  });

  factory Genre.fromJson(Map<String, dynamic> json, {List<Song>? songs}) {
    // Parse createdAt safely
    DateTime? parseCreatedAt(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.parse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    return Genre(
      id: json['id']?.toString() ?? json['category']['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['category']['name']?.toString() ?? 'Unknown Genre',
      slug: json['slug']?.toString() ?? json['category']['slug']?.toString() ?? '',
      image: json['image']?.toString() ?? json['category']['image']?.toString(),
      icon: json['icon']?.toString() ?? json['category']['icon']?.toString(),
      video: json['video']?.toString(),
      description: json['description']?.toString(),
      songs: songs,
      createdAt: parseCreatedAt(json['created_at']), // Parse createdAt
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
      'description': description,
      'songs': songs?.map((song) => song.toJson()).toList(),
      'created_at': createdAt?.toIso8601String(),
    };
  }

  Genre copyWith({
    String? id,
    String? name,
    String? slug,
    String? image,
    String? icon,
    String? video,
    String? description,
    List<Song>? songs,
    DateTime? createdAt,
  }) {
    return Genre(
      id: id ?? this.id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      image: image ?? this.image,
      icon: icon ?? this.icon,
      video: video ?? this.video,
      description: description ?? this.description,
      songs: songs ?? this.songs,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}