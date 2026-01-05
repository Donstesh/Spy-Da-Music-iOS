import 'package:spyda_music/core/models/song_model.dart';

class SinglesModel {
  final String id;
  final String title;
  final String? artist;
  final int artistId;
  final String? album;
  final String image;
  final String audioUrl;
  final double price;
  final String audioDownload;

  // New properties from JSON response
  final int plays;
  final bool isExplicit;
  final bool isInstrumental;
  final bool isNewRelease;
  final String? genre;
  final String? isrcCode;
  final List<String> producers;
  final int? bpm;
  final String? description;
  final String? audioFormat;
  final String? category;
  final String? copyright;
  final String? publisher;
  final DateTime? createdAt;
  final int categoryId;
  final bool isFree;

  const SinglesModel({
    required this.id,
    required this.title,
    this.artist,
    required this.artistId,
    this.album,
    required this.image,
    required this.audioUrl,
    required this.price,
    required this.audioDownload,

    // New properties
    required this.plays,
    required this.isExplicit,
    required this.isInstrumental,
    required this.isNewRelease,
    this.genre,
    this.isrcCode,
    required this.producers,
    this.bpm,
    this.description,
    this.audioFormat,
    this.category,
    this.copyright,
    this.publisher,
    this.createdAt, // Updated type
    required this.categoryId,
    required this.isFree,
  });

  factory SinglesModel.fromJson(Map<String, dynamic> json) {
    // Parse plays - handle both string and int
    int parsePlays(dynamic playsData) {
      if (playsData is int) return playsData;
      if (playsData is String) return int.tryParse(playsData) ?? 0;
      return 0;
    }

    // Parse boolean fields - handle both int (0/1) and bool
    bool parseBool(dynamic boolData) {
      if (boolData is bool) return boolData;
      if (boolData is int) return boolData == 1;
      if (boolData is String) return boolData == '1' || boolData.toLowerCase() == 'true';
      return false;
    }

    // Parse producers
    List<String> parseProducers(dynamic producersData) {
      if (producersData is List) {
        return producersData.map((producer) {
          if (producer is Map<String, dynamic>) {
            return producer['name']?.toString() ?? 'Unknown Producer';
          }
          return producer.toString();
        }).toList();
      }
      return [];
    }

    // Parse category name
    String? parseCategory(dynamic categoryData) {
      if (categoryData is Map<String, dynamic>) {
        return categoryData['name']?.toString();
      }
      return null;
    }

    // Parse copyright
    String? parseCopyright(dynamic copyrightData) {
      if (copyrightData is Map<String, dynamic>) {
        return copyrightData['name']?.toString();
      }
      return null;
    }

    // Parse publisher
    String? parsePublisher(dynamic publisherData) {
      if (publisherData is Map<String, dynamic>) {
        return publisherData['name']?.toString();
      }
      return null;
    }

    // Parse artist name
    String? parseArtist(dynamic artistData) {
      if (artistData is Map<String, dynamic>) {
        return artistData['name']?.toString();
      }
      if (artistData is String) return artistData;
      return null;
    }

    // Parse dates safely
    DateTime? parseDate(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.tryParse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    return SinglesModel(
      id: json['id'].toString(),
      title: json['name']?.toString() ?? 'Unknown Track',
      artistId: (json['artist_id'] as int?) ?? 0,
      artist: parseArtist(json['artist']),
      album: json['album'] is Map ? json['album']['name']?.toString() : null,
      image: json['image']?.toString() ?? '',
      audioUrl: json['audio_file']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      audioDownload: json['audio_download']?.toString() ?? json['audo_download']?.toString() ?? '',

      // New properties
      plays: parsePlays(json['plays']),
      isExplicit: parseBool(json['is_explicit']),
      isInstrumental: parseBool(json['is_instrument']),
      isNewRelease: parseBool(json['is_new_release']),
      genre: parseCategory(json['category']), // Using category name as genre
      isrcCode: json['isrc_code']?.toString(),
      producers: parseProducers(json['producers']),
      bpm: json['bpm'] is int ? json['bpm'] : (json['bpm'] is String ? int.tryParse(json['bpm']) : null),
      description: json['description']?.toString(),
      audioFormat: _deriveAudioFormat(json['audio_file']), // Derive from audio file extension
      category: parseCategory(json['category']),
      copyright: parseCopyright(json['copyright']),
      publisher: parsePublisher(json['publisher']),
      createdAt: parseDate(json['created_at']), // Now returns DateTime?
      categoryId: (json['category_id'] as int?) ?? 0,
      isFree: parseBool(json['is_free']),
    );
  }

  // Helper method to derive audio format from file extension
  static String? _deriveAudioFormat(String? audioUrl) {
    if (audioUrl == null || audioUrl.isEmpty) return null;

    final uri = Uri.tryParse(audioUrl);
    if (uri == null) return null;

    final path = uri.path;
    final extension = path.split('.').last.toLowerCase();

    return extension.isNotEmpty ? extension.toUpperCase() : null;
  }

  // Convert to Song with all required parameters - FIXED VERSION
  Song toSong() {
    return Song(
      id: id,
      title: title,
      artist: artist ?? 'Unknown Artist',
      album: album,
      image: image,
      audioUrl: audioUrl,
      price: price,
      plays: plays,
      isExplicit: isExplicit,
      isInstrumental: isInstrumental,
      isNewRelease: isNewRelease,
      producers: producers,
      category: category,
      isrcCode: isrcCode,
      copyright: copyright,
      publisher: publisher,
      createdAt: createdAt?.toIso8601String(), // Convert DateTime to String
    );
  }

  // Alternative: Convert to JSON and then to Song using Song.fromJson()
  Song toSongViaJson() {
    return Song.fromJson(toSongJson());
  }

  // Convert to JSON format compatible with Song.fromJson()
  Map<String, dynamic> toSongJson() {
    return {
      'id': id,
      'name': title,
      'artist': {'name': artist ?? 'Unknown Artist'},
      'album': album != null ? {'name': album} : null,
      'image': image,
      'audio_file': audioUrl,
      'price': price,
      'plays': plays,
      'is_explicit': isExplicit ? 1 : 0,
      'is_instrument': isInstrumental ? 1 : 0,
      'is_new_release': isNewRelease ? 1 : 0,
      'producers': producers.map((name) => {'name': name}).toList(),
      'category': category != null ? {'name': category} : null,
      'isrc_code': isrcCode,
      'copyright': copyright != null ? {'name': copyright} : null,
      'publisher': publisher != null ? {'name': publisher} : null,
      'created_at': createdAt?.toIso8601String(), // Convert DateTime to String
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': title,
      'artist_id': artistId,
      'artist': artist != null ? {'name': artist} : null,
      'album': album != null ? {'name': album} : null,
      'image': image,
      'audio_file': audioUrl,
      'price': price,
      'audio_download': audioDownload,
      'plays': plays,
      'is_explicit': isExplicit ? 1 : 0,
      'is_instrument': isInstrumental ? 1 : 0,
      'is_new_release': isNewRelease ? 1 : 0,
      'producers': producers.map((name) => {'name': name}).toList(),
      'category': category != null ? {'name': category} : null,
      'isrc_code': isrcCode,
      'bpm': bpm,
      'description': description,
      'audio_format': audioFormat,
      'copyright': copyright != null ? {'name': copyright} : null,
      'publisher': publisher != null ? {'name': publisher} : null,
      'created_at': createdAt?.toIso8601String(), // Convert DateTime to String
      'category_id': categoryId,
      'is_free': isFree ? 1 : 0,
    };
  }

  // CopyWith method for easier updates
  SinglesModel copyWith({
    String? id,
    String? title,
    String? artist,
    int? artistId,
    String? album,
    String? image,
    String? audioUrl,
    double? price,
    String? audioDownload,
    int? plays,
    bool? isExplicit,
    bool? isInstrumental,
    bool? isNewRelease,
    String? genre,
    String? isrcCode,
    List<String>? producers,
    int? bpm,
    String? description,
    String? audioFormat,
    String? category,
    String? copyright,
    String? publisher,
    DateTime? createdAt, // Updated type
    int? categoryId,
    bool? isFree,
  }) {
    return SinglesModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      artistId: artistId ?? this.artistId,
      album: album ?? this.album,
      image: image ?? this.image,
      audioUrl: audioUrl ?? this.audioUrl,
      price: price ?? this.price,
      audioDownload: audioDownload ?? this.audioDownload,
      plays: plays ?? this.plays,
      isExplicit: isExplicit ?? this.isExplicit,
      isInstrumental: isInstrumental ?? this.isInstrumental,
      isNewRelease: isNewRelease ?? this.isNewRelease,
      genre: genre ?? this.genre,
      isrcCode: isrcCode ?? this.isrcCode,
      producers: producers ?? this.producers,
      bpm: bpm ?? this.bpm,
      description: description ?? this.description,
      audioFormat: audioFormat ?? this.audioFormat,
      category: category ?? this.category,
      copyright: copyright ?? this.copyright,
      publisher: publisher ?? this.publisher,
      createdAt: createdAt ?? this.createdAt,
      categoryId: categoryId ?? this.categoryId,
      isFree: isFree ?? this.isFree,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SinglesModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'SinglesModel(id: $id, title: $title, artist: $artist, audioUrl: $audioUrl)';
  }
}

// Singles response class for API responses
class SinglesResponse {
  final List<SinglesModel> singles;
  final int total;
  final int currentPage;
  final int lastPage;
  final bool hasMore;
  final String? headerImage;

  SinglesResponse({
    required this.singles,
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.hasMore,
    this.headerImage,
  });

  factory SinglesResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final musicData = data is Map ? data['music'] : null;

    List<SinglesModel> singlesList = [];

    if (musicData != null && musicData['data'] is List) {
      singlesList = (musicData['data'] as List).map((single) => SinglesModel.fromJson(single)).toList();
    } else if (json['data'] is List) {
      singlesList = (json['data'] as List).map((single) => SinglesModel.fromJson(single)).toList();
    } else if (json['singles'] is List) {
      singlesList = (json['singles'] as List).map((single) => SinglesModel.fromJson(single)).toList();
    }

    final headerImage = data is Map ? data['header_image'] : null;

    return SinglesResponse(
      singles: singlesList,
      total: musicData?['total'] ?? json['total'] ?? 0,
      currentPage: musicData?['current_page'] ?? json['current_page'] ?? 1,
      lastPage: musicData?['last_page'] ?? json['last_page'] ?? 1,
      hasMore: musicData?['has_more'] ?? (musicData?['current_page'] ?? 1) < (musicData?['last_page'] ?? 1),
      headerImage: headerImage?.toString(),
    );
  }

  // Convert all singles to Song list - FIXED VERSION
  List<Song> toSongList() {
    return singles.map((single) => single.toSong()).toList();
  }

  // Alternative: Convert using JSON method
  List<Song> toSongListViaJson() {
    return singles.map((single) => single.toSongViaJson()).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'data': singles.map((single) => single.toJson()).toList(),
      'total': total,
      'current_page': currentPage,
      'last_page': lastPage,
      'has_more': hasMore,
      if (headerImage != null) 'header_image': headerImage,
    };
  }

  @override
  String toString() {
    return 'SinglesResponse(singles: ${singles.length}, total: $total, currentPage: $currentPage)';
  }
}

// Extension methods for easy conversion
extension SinglesModelExtensions on SinglesModel {
  Song get asSong => toSong();
}

extension SinglesResponseExtensions on SinglesResponse {
  List<Song> get asSongList => toSongList();
}

// Utility class for type-safe conversions
class PlaylistConverter {
  static List<Song> convertToSongList(List<dynamic> items) {
    return items.map((item) {
      if (item is Song) {
        return item;
      } else if (item is SinglesModel) {
        return item.toSong();
      } else {
        throw ArgumentError('Cannot convert type ${item.runtimeType} to Song');
      }
    }).toList();
  }

  static List<SinglesModel> convertToSinglesList(List<dynamic> items) {
    return items.map((item) {
      if (item is SinglesModel) {
        return item;
      } else {
        throw ArgumentError('Cannot convert type ${item.runtimeType} to SinglesModel');
      }
    }).toList();
  }
}