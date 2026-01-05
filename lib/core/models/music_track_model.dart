import 'package:spyda_music/core/models/song_model.dart';

class MusicTrack {
  final String id;
  final String name;
  final String artist;
  final String? album;
  final String audioUrl;
  final String imageUrl;
  final double price;
  final String? description;
  final int plays;

  MusicTrack({
    required this.id,
    required this.name,
    required this.artist,
    this.album,
    required this.audioUrl,
    required this.imageUrl,
    required this.price,
    this.description,
    required this.plays,
  });

  factory MusicTrack.fromJson(Map<String, dynamic> json) {
    return MusicTrack(
      id: json['id'].toString(),
      name: json['name'] as String? ?? 'Unknown Track',
      artist: json['artist'] is Map
          ? (json['artist']['name'] as String?) ?? 'Unknown Artist'
          : 'Unknown Artist',
      album: json['album'] is Map
          ? (json['album']['name'] as String?)
          : null,
      audioUrl: json['audio_file'] as String? ?? '',
      imageUrl: json['image'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String?,
      plays: int.tryParse(json['plays']?.toString() ?? '0') ?? 0,
    );
  }

  // Convert to Song model with all required parameters
  Song toSong() {
    return Song(
      id: id,
      title: name,
      artist: artist,
      album: album,
      image: imageUrl,
      audioUrl: audioUrl,
      price: price,
      plays: plays,
      isExplicit: false, // Default value since not available
      isInstrumental: false, // Default value since not available
      isNewRelease: false, // Default value since not available
      producers: [], // Empty list since not available
      category: null, // Not available
      isrcCode: null, // Not available
      copyright: null, // Not available
      publisher: null, // Not available
      createdAt: null, // Not available
    );
  }

  // Alternative: Convert to JSON and then to Song using Song.fromJson()
  Song toSongViaJson() {
    return Song.fromJson({
      'id': id,
      'name': name,
      'artist': {'name': artist},
      'album': album != null ? {'name': album} : null,
      'audio_file': audioUrl,
      'image': imageUrl,
      'price': price,
      'plays': plays,
      'is_explicit': 0,
      'is_instrument': 0,
      'is_new_release': 0,
      'producers': [],
    });
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'artist': {'name': artist},
      'album': album != null ? {'name': album} : null,
      'audio_file': audioUrl,
      'image': imageUrl,
      'price': price,
      'description': description,
      'plays': plays,
    };
  }

  // Optional: Add a copyWith method for easier updates
  MusicTrack copyWith({
    String? id,
    String? name,
    String? artist,
    String? album,
    String? audioUrl,
    String? imageUrl,
    double? price,
    String? description,
    int? plays,
  }) {
    return MusicTrack(
      id: id ?? this.id,
      name: name ?? this.name,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      audioUrl: audioUrl ?? this.audioUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      price: price ?? this.price,
      description: description ?? this.description,
      plays: plays ?? this.plays,
    );
  }
}

// Music track response class for API responses
class MusicTrackResponse {
  final List<MusicTrack> tracks;
  final int total;
  final int currentPage;
  final int lastPage;
  final bool hasMore;

  MusicTrackResponse({
    required this.tracks,
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.hasMore,
  });

  factory MusicTrackResponse.fromJson(Map<String, dynamic> json) {
    final tracksData = json['data'] ?? json['tracks'] ?? [];
    return MusicTrackResponse(
      tracks: (tracksData as List).map((track) => MusicTrack.fromJson(track)).toList(),
      total: json['total'] ?? 0,
      currentPage: json['current_page'] ?? json['page'] ?? 1,
      lastPage: json['last_page'] ?? json['total_pages'] ?? 1,
      hasMore: json['has_more'] ?? (json['current_page'] ?? 1) < (json['last_page'] ?? 1),
    );
  }

  // Convert all tracks to Song list
  List<Song> toSongList() {
    return tracks.map((track) => track.toSong()).toList();
  }

  // Alternative: Convert using JSON method
  List<Song> toSongListViaJson() {
    return tracks.map((track) => track.toSongViaJson()).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'data': tracks.map((track) => track.toJson()).toList(),
      'total': total,
      'current_page': currentPage,
      'last_page': lastPage,
      'has_more': hasMore,
    };
  }
}

// Extension methods for easy conversion
extension MusicTrackExtensions on MusicTrack {
  Song get asSong => toSong();
}

extension MusicTrackResponseExtensions on MusicTrackResponse {
  List<Song> get asSongList => toSongList();
}