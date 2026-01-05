// lib/core/models/label_model.dart
import 'package:spyda_music/core/models/song_model.dart';

class Label {
  final int id;
  final String name;
  final String image;
  final String? description;
  final String? foundedYear;
  final String? location;
  final String? website;
  final List<Song> music;

  Label({
    required this.id,
    required this.name,
    required this.image,
    this.description,
    this.foundedYear,
    this.location,
    this.website,
    this.music = const [],
  });

  factory Label.fromJson(Map<String, dynamic> json) {
    return Label(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      image: json['image'] ?? '',
      description: json['description'],
      foundedYear: json['founded_year']?.toString(),
      location: json['location'],
      website: json['website'],
    );
  }

  Label copyWith({
    List<Song>? music,
  }) {
    return Label(
      id: id,
      name: name,
      image: image,
      description: description,
      foundedYear: foundedYear,
      location: location,
      website: website,
      music: music ?? this.music,
    );
  }
}