import 'package:spyda_music/core/models/song_model.dart';

class Artist {
  final String id;
  final String name;
  final String slug;
  final String? image;
  final String? headerImage;
  final String? biography;
  final String? copyright;
  final String? publisher;
  final String? copyrightDate;
  final bool isFeatured;
  final List<Song> music;
  final DateTime? createdAt;

  Artist({
    required this.id,
    required this.name,
    required this.slug,
    this.image,
    this.headerImage,
    this.biography,
    this.copyright,
    this.publisher,
    this.copyrightDate,
    this.isFeatured = false,
    required this.music,
    this.createdAt,
  });

  factory Artist.fromJson(Map<String, dynamic> json, {List<Song> music = const []}) {
    DateTime? parseCreatedAt(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.parse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    return Artist(
      id: json['id'].toString(),
      name: json['name'],
      slug: json['slug'],
      image: json['image'],
      headerImage: json['header_image'],
      biography: json['biography'],
      copyright: json['copyright'],
      publisher: json['publisher'],
      copyrightDate: json['copyright_date'],
      isFeatured: json['is_featured'] == 1,
      music: music,
      createdAt: parseCreatedAt(json['created_at']),
    );
  }

  Artist copyWith({
    List<Song>? music,
    DateTime? createdAt,
  }) {
    return Artist(
      id: id,
      name: name,
      slug: slug,
      image: image,
      headerImage: headerImage,
      biography: biography,
      copyright: copyright,
      publisher: publisher,
      copyrightDate: copyrightDate,
      isFeatured: isFeatured,
      music: music ?? this.music,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}