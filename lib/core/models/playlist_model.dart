// playlist_model.dart
import 'package:spyda_music/core/models/song_model.dart';

class Playlist {
  final String id;
  final String name;
  final String image;
  final String? description;

  Playlist({
    required this.id,
    required this.name,
    required this.image,
    this.description,
  });

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'].toString(),
      name: json['name'],
      image: json['image'],
      description: json['description'],
    );
  }
}

class PlaylistDetail {
  final String id;
  final String name;
  final String image;
  final String? description;
  final String createdBy;
  final List<Song> songs;

  PlaylistDetail({
    required this.id,
    required this.name,
    required this.image,
    this.description,
    required this.createdBy,
    required this.songs,
  });

  factory PlaylistDetail.fromJson(Map<String, dynamic> json) {
    final songsData = json['music'] as List;
    final songs = songsData.map((songJson) => Song.fromJson(songJson)).toList();

    return PlaylistDetail(
      id: json['id'].toString(),
      name: json['name'],
      image: json['image'],
      description: json['description'],
      createdBy: json['createBy'],
      songs: songs,
    );
  }
}