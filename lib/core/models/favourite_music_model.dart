import 'package:spyda_music/core/models/song_model.dart';

class FavouriteMusic {
  final int musicId;
  final String name;
  final double price;
  final String audioFile;
  final String image;
  final String artistName;
  final String audioDownload;
  final String dataAudio;
  final String dcId;
  final DateTime createdAt; // Add createdAt field

  FavouriteMusic({
    required this.musicId,
    required this.name,
    required this.price,
    required this.audioFile,
    required this.image,
    required this.artistName,
    required this.audioDownload,
    required this.dataAudio,
    required this.dcId,
    required this.createdAt, // Add to constructor
  });

  factory FavouriteMusic.fromJson(Map<String, dynamic> json) {
    return FavouriteMusic(
      musicId: json['music_id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      audioFile: json['audio_file'] as String? ?? '',
      image: json['image'] as String? ?? '',
      artistName: json['artist_name'] as String? ?? '',
      audioDownload: json['audo_download'] as String? ?? '',
      dataAudio: json['dataAudio'] as String? ?? '',
      dcId: json['dcId'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(), // Fallback to current time if null
    );
  }

  // Convert FavouriteMusic to Song with all required parameters
  Song toSong() {
    return Song(
      id: musicId.toString(),
      title: name,
      artist: artistName,
      album: null,
      image: image,
      audioUrl: audioFile,
      price: price,
      plays: 0,
      isExplicit: false,
      isInstrumental: false,
      isNewRelease: false,
      producers: [],
      category: null,
      isrcCode: null,
      copyright: null,
      publisher: null,
      createdAt: createdAt.toIso8601String(), // Convert DateTime to String
    );
  }

  // Alternative: Convert to JSON and then to Song using Song.fromJson()
  Song toSongViaJson() {
    return Song.fromJson({
      'id': musicId.toString(),
      'name': name,
      'artist': {'name': artistName},
      'price': price,
      'audio_file': audioFile,
      'image': image,
      'plays': 0,
      'is_explicit': 0,
      'is_instrument': 0,
      'is_new_release': 0,
      'producers': [],
      'created_at': createdAt.toIso8601String(),
    });
  }

  Map<String, dynamic> toJson() {
    return {
      'music_id': musicId,
      'name': name,
      'price': price,
      'audio_file': audioFile,
      'image': image,
      'artist_name': artistName,
      'audo_download': audioDownload,
      'dataAudio': dataAudio,
      'dcId': dcId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class FavouriteResponse {
  final List<FavouriteMusic> favouriteMusic;
  final String headerImage;

  FavouriteResponse({
    required this.favouriteMusic,
    required this.headerImage,
  });

  factory FavouriteResponse.fromJson(Map<String, dynamic> json) {
    var musicList = (json['favourite_music'] as List?)
        ?.map((music) => FavouriteMusic.fromJson(music))
        .toList() ?? [];

    // Sort by createdAt in Dart as well for consistency
    musicList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return FavouriteResponse(
      favouriteMusic: musicList,
      headerImage: json['header_image'] as String? ?? '',
    );
  }

  // Convert all favourite music to Song list
  List<Song> toSongList() {
    return favouriteMusic.map((favMusic) => favMusic.toSong()).toList();
  }

  // Alternative: Convert using JSON method
  List<Song> toSongListViaJson() {
    return favouriteMusic.map((favMusic) => favMusic.toSongViaJson()).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'favourite_music': favouriteMusic.map((music) => music.toJson()).toList(),
      'header_image': headerImage,
    };
  }
}

// Extension method for easy conversion
extension FavouriteMusicExtensions on FavouriteMusic {
  Song get asSong => toSong();
}

extension FavouriteResponseExtensions on FavouriteResponse {
  List<Song> get asSongList => toSongList();
}