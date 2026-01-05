import 'package:spyda_music/core/models/song_model.dart';

class HistoryItem {
  final int musicId;
  final String name;
  final double price;
  final String audioFile;
  final String image;
  final String artistName;
  final int listenCount;
  final int downloadCount;

  HistoryItem({
    required this.musicId,
    required this.name,
    required this.price,
    required this.audioFile,
    required this.image,
    required this.artistName,
    required this.listenCount,
    required this.downloadCount,
  });

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      musicId: json['music_id'] ?? 0,
      name: json['name'] ?? 'Unknown Track',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      audioFile: json['audio_file'] ?? '',
      image: json['image'] ?? '',
      artistName: json['artist_name'] ?? 'Unknown Artist',
      listenCount: json['listen'] ?? 0,
      downloadCount: json['download'] ?? 0,
    );
  }

  // Convert HistoryItem to Song with all required parameters
  Song toSong() {
    return Song(
      id: musicId.toString(),
      title: name,
      artist: artistName,
      album: null, // Not available in HistoryItem
      image: image,
      audioUrl: audioFile,
      price: price,
      plays: listenCount, // Using listenCount as plays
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
      'id': musicId.toString(),
      'name': name,
      'artist': {'name': artistName},
      'price': price,
      'audio_file': audioFile,
      'image': image,
      'plays': listenCount, // Using listenCount as plays
      'is_explicit': 0,
      'is_instrument': 0,
      'is_new_release': 0,
      'producers': [],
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
      'listen': listenCount,
      'download': downloadCount,
    };
  }
}

// History response class for API responses
class HistoryResponse {
  final List<HistoryItem> history;
  final int total;
  final bool hasMore;

  HistoryResponse({
    required this.history,
    required this.total,
    required this.hasMore,
  });

  factory HistoryResponse.fromJson(Map<String, dynamic> json) {
    final historyData = json['history'] ?? [];
    return HistoryResponse(
      history: (historyData as List).map((item) => HistoryItem.fromJson(item)).toList(),
      total: json['total'] ?? 0,
      hasMore: json['has_more'] ?? false,
    );
  }

  // Convert all history items to Song list
  List<Song> toSongList() {
    return history.map((historyItem) => historyItem.toSong()).toList();
  }

  // Alternative: Convert using JSON method
  List<Song> toSongListViaJson() {
    return history.map((historyItem) => historyItem.toSongViaJson()).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'history': history.map((item) => item.toJson()).toList(),
      'total': total,
      'has_more': hasMore,
    };
  }
}

// Extension methods for easy conversion
extension HistoryItemExtensions on HistoryItem {
  Song get asSong => toSong();
}

extension HistoryResponseExtensions on HistoryResponse {
  List<Song> get asSongList => toSongList();
}