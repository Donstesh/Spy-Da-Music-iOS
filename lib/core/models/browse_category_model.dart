import 'package:spyda_music/core/models/song_model.dart';

class BrowseCategory {
  final String id;
  final String name;
  final String slug;
  final String? image;
  final String? icon;
  final String? video;
  final String? description;
  final List<Song>? songs;

  BrowseCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.image,
    this.icon,
    this.video,
    this.description,
    this.songs,
  });

  factory BrowseCategory.fromJson(Map<String, dynamic> json) {
    List<Song>? songs;
    if (json['music'] != null && json['music']['data'] != null) {
      songs = (json['music']['data'] as List)
          .map((songJson) => Song.fromJson(songJson))
          .toList();
    }

    return BrowseCategory(
      id: json['id']?.toString() ?? json['category']['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['category']['name']?.toString() ?? 'Unknown Category',
      slug: json['slug']?.toString() ?? json['category']['slug']?.toString() ?? '',
      image: json['image']?.toString() ?? json['category']['image']?.toString(),
      icon: json['icon']?.toString() ?? json['category']['icon']?.toString(),
      video: json['video']?.toString(),
      description: json['description']?.toString(),
      songs: songs,
    );
  }
}