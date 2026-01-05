import 'package:spyda_music/core/models/song_model.dart';

class Album {
  final String id;
  final String name;
  final String slug;
  final String image;
  final String? copyright;
  final String? publisher;
  final String? copyrightDate;
  final String? description;
  final List<Song> songs;
  final String? artistName;

  Album({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
    this.copyright,
    this.publisher,
    this.copyrightDate,
    this.description,
    required this.songs,
    this.artistName,
  });

  factory Album.fromJson(Map<String, dynamic> json, {List<Song> songs = const []}) {
    // Extract artist name from album data or first song
    String? artistName;

    // Try different possible locations for artist data
    if (json['artist'] != null) {
      if (json['artist'] is Map) {
        artistName = json['artist']['name'];
      } else if (json['artist'] is String) {
        artistName = json['artist'];
      }
    } else if (json['artist_name'] != null) {
      artistName = json['artist_name'];
    } else if (json['artistName'] != null) {
      artistName = json['artistName'];
    } else if (songs.isNotEmpty && songs.first.artist != null) {
      // Fallback to first song's artist
      artistName = songs.first.artist;
    }

    return Album(
      id: json['id'].toString(),
      name: json['name'] ?? 'Unknown Album',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
      copyright: json['copyright'],
      publisher: json['publisher'],
      copyrightDate: json['copyright_date'],
      description: json['description'],
      songs: songs,
      artistName: artistName,
    );
  }
}