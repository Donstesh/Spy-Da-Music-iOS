class Song {
  final String id;
  final String title;
  final String artist;
  final String? album;
  final String image;
  final String audioUrl;
  final double price;
  final int plays;
  final bool isExplicit;
  final bool isInstrumental;
  final bool isNewRelease;
  final List<String> producers;
  final String? category;
  final String? isrcCode;
  final String? copyright;
  final String? publisher;
  final String? createdAt;
  final String? localImagePath;
  final String? localAudioPath;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    this.album,
    required this.image,
    required this.audioUrl,
    required this.price,
    required this.plays,
    required this.isExplicit,
    required this.isInstrumental,
    required this.isNewRelease,
    required this.producers,
    this.category,
    this.isrcCode,
    this.copyright,
    this.publisher,
    this.createdAt,
    this.localImagePath,
    this.localAudioPath,
  });

  factory Song.fromJson(Map<String, dynamic> json) {
    // Handle artist name extraction from multiple possible fields
    String extractArtistName(Map<String, dynamic> data) {
      // Try different possible field names for artist
      if (data['artist_name'] != null && data['artist_name'].toString().isNotEmpty) {
        return data['artist_name'].toString();
      }
      if (data['artist'] is Map && data['artist']['name'] != null) {
        return data['artist']['name'].toString();
      }
      if (data['artist'] is String && data['artist'].toString().isNotEmpty) {
        return data['artist'].toString();
      }
      if (data['artist_name'] is Map && data['artist_name']['name'] != null) {
        return data['artist_name']['name'].toString();
      }
      return 'Unknown Artist';
    }

    // Handle producers list
    final producersData = json['producers'] ?? [];
    final List<String> producers = producersData is List
        ? producersData.map((producer) {
      if (producer is Map) {
        return producer['name']?.toString() ?? '';
      }
      return producer.toString();
    }).where((name) => name.isNotEmpty).toList()
        : [];

    // Fix image URL - remove any incorrect paths
    String imageUrl = json['image']?.toString() ?? '';
    if (imageUrl.isNotEmpty) {
      // Fix common URL issues
      imageUrl = imageUrl.replaceAll('/public/storage/', '/storage/');
      imageUrl = imageUrl.replaceAll('//storage/', '/storage/');

      // Ensure it's a complete URL
      if (imageUrl.startsWith('/')) {
        imageUrl = 'https://spy-damusic.com$imageUrl';
      }
    }

    return Song(
      id: json['id']?.toString() ?? json['music_id']?.toString() ?? '0',
      title: json['name']?.toString() ?? 'Unknown Track',
      artist: extractArtistName(json),
      album: json['album'] is Map ? json['album']['name']?.toString() : null,
      image: imageUrl,
      audioUrl: json['audio_file']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      plays: int.tryParse(json['plays']?.toString() ?? '0') ?? 0,
      isExplicit: json['is_explicit'] == 1 || json['is_explicit'] == true,
      isInstrumental: json['is_instrument'] == 1 || json['is_instrument'] == true,
      isNewRelease: json['is_new_release'] == 1 || json['is_new_release'] == true,
      producers: producers,
      category: json['category'] is Map ? json['category']['name']?.toString() : null,
      isrcCode: json['isrc_code']?.toString(),
      copyright: json['copyright'] is Map ? json['copyright']['name']?.toString() : null,
      publisher: json['publisher'] is Map ? json['publisher']['name']?.toString() : null,
      createdAt: json['created_at']?.toString(),
      localImagePath: json['local_image_path']?.toString(),
      localAudioPath: json['local_audio_path']?.toString(),
    );
  }

  // Helper methods
  bool get hasLocalImage => localImagePath != null && localImagePath!.isNotEmpty;
  bool get hasLocalAudio => localAudioPath != null && localAudioPath!.isNotEmpty;
  bool get isDownloaded => hasLocalAudio;

  // Get the effective image path (local if available, otherwise network)
  String get effectiveImagePath {
    if (hasLocalImage) {
      return localImagePath!;
    }
    return image;
  }

  // Get the effective audio path (local if available, otherwise network)
  String get effectiveAudioPath {
    if (hasLocalAudio) {
      return localAudioPath!;
    }
    return audioUrl;
  }

  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? image,
    String? audioUrl,
    double? price,
    int? plays,
    bool? isExplicit,
    bool? isInstrumental,
    bool? isNewRelease,
    List<String>? producers,
    String? category,
    String? isrcCode,
    String? copyright,
    String? publisher,
    String? createdAt,
    String? localImagePath,
    String? localAudioPath,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      image: image ?? this.image,
      audioUrl: audioUrl ?? this.audioUrl,
      price: price ?? this.price,
      plays: plays ?? this.plays,
      isExplicit: isExplicit ?? this.isExplicit,
      isInstrumental: isInstrumental ?? this.isInstrumental,
      isNewRelease: isNewRelease ?? this.isNewRelease,
      producers: producers ?? this.producers,
      category: category ?? this.category,
      isrcCode: isrcCode ?? this.isrcCode,
      copyright: copyright ?? this.copyright,
      publisher: publisher ?? this.publisher,
      createdAt: createdAt ?? this.createdAt,
      localImagePath: localImagePath ?? this.localImagePath,
      localAudioPath: localAudioPath ?? this.localAudioPath,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': title,
      'artist_name': artist,
      'album': album != null ? {'name': album} : null,
      'image': image,
      'audio_file': audioUrl,
      'price': price,
      'plays': plays,
      'is_explicit': isExplicit ? 1 : 0,
      'is_instrument': isInstrumental ? 1 : 0,
      'is_new_release': isNewRelease ? 1 : 0,
      'producers': producers.map((producer) => {'name': producer}).toList(),
      'category': category != null ? {'name': category} : null,
      'isrc_code': isrcCode,
      'copyright': copyright != null ? {'name': copyright} : null,
      'publisher': publisher != null ? {'name': publisher} : null,
      'created_at': createdAt,
      'local_image_path': localImagePath,
      'local_audio_path': localAudioPath,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is Song &&
              runtimeType == other.runtimeType &&
              id == other.id;

  @override
  int get hashCode => id.hashCode;
}