class NewRelease {
  final String id;
  final String name;
  final double price;
  final String audioFile;
  final String image;
  final String? artistId;
  final String? albumId;
  final String? audioDownload;
  final String? categoryId;
  final String? description;
  final String? longDescription;
  final String? isrcCode;
  final int plays;
  final bool isExplicit;
  final bool isInstrumental;
  final bool isNewRelease;
  final String? copyright;
  final String? publisher;
  final String? category;
  final String? artistName;
  final List<String> producers;
  final DateTime? createdAt;
  final DateTime? copyrightDate;
  final DateTime? publisherDate;

  NewRelease({
    required this.id,
    required this.name,
    required this.price,
    required this.audioFile,
    required this.image,
    this.artistId,
    this.albumId,
    this.audioDownload,
    this.categoryId,
    this.description,
    this.longDescription,
    this.isrcCode,
    required this.plays,
    required this.isExplicit,
    required this.isInstrumental,
    required this.isNewRelease,
    this.copyright,
    this.publisher,
    this.category,
    this.artistName,
    required this.producers,
    this.createdAt,
    this.copyrightDate,
    this.publisherDate,
  });

  factory NewRelease.fromJson(Map<String, dynamic> json) {
    // Extract producers from JSON array
    final producersList = (json['producers'] as List<dynamic>?)
        ?.map((producer) => producer['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList() ?? [];

    // Parse dates safely
    DateTime? parseDate(dynamic dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.tryParse(dateString.toString());
      } catch (e) {
        return null;
      }
    }

    return NewRelease(
      id: json['id'].toString(),
      name: json['name'] ?? 'Unknown Track',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      audioFile: json['audio_file'] ?? '',
      image: json['image'] ?? '',
      artistId: json['artist_id']?.toString(),
      albumId: json['album_id']?.toString(),
      audioDownload: json['audio_download']?.toString(),
      categoryId: json['category_id']?.toString(),
      description: json['description']?.toString(),
      longDescription: json['long_description']?.toString(),
      isrcCode: json['isrc_code']?.toString(),
      plays: int.tryParse(json['plays']?.toString() ?? '0') ?? 0,
      isExplicit: json['is_explicit'] == 1,
      isInstrumental: json['is_instrument'] == 1,
      isNewRelease: json['is_new_release'] == 1,
      copyright: json['copyright'] is Map ? json['copyright']['name'] : json['copyright']?.toString(),
      publisher: json['publisher'] is Map ? json['publisher']['name'] : json['publisher']?.toString(),
      category: json['category'] is Map ? json['category']['name'] : json['category']?.toString(),
      artistName: json['artist'] is Map ? json['artist']['name'] : json['artist']?.toString(),
      producers: producersList,
      createdAt: parseDate(json['created_at']),
      copyrightDate: parseDate(json['copyright_date']),
      publisherDate: parseDate(json['publisher_date']),
    );
  }

  // Add toJson method for completeness
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'audio_file': audioFile,
      'image': image,
      'artist_id': artistId,
      'album_id': albumId,
      'audio_download': audioDownload,
      'category_id': categoryId,
      'description': description,
      'long_description': longDescription,
      'isrc_code': isrcCode,
      'plays': plays,
      'is_explicit': isExplicit,
      'is_instrumental': isInstrumental,
      'is_new_release': isNewRelease,
      'copyright': copyright,
      'publisher': publisher,
      'category': category,
      'artist_name': artistName,
      'producers': producers,
      'created_at': createdAt?.toIso8601String(),
      'copyright_date': copyrightDate?.toIso8601String(),
      'publisher_date': publisherDate?.toIso8601String(),
    };
  }

  // Optional: Add copyWith method for easier updates
  NewRelease copyWith({
    String? id,
    String? name,
    double? price,
    String? audioFile,
    String? image,
    String? artistId,
    String? albumId,
    String? audioDownload,
    String? categoryId,
    String? description,
    String? longDescription,
    String? isrcCode,
    int? plays,
    bool? isExplicit,
    bool? isInstrumental,
    bool? isNewRelease,
    String? copyright,
    String? publisher,
    String? category,
    String? artistName,
    List<String>? producers,
    DateTime? createdAt,
    DateTime? copyrightDate,
    DateTime? publisherDate,
  }) {
    return NewRelease(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      audioFile: audioFile ?? this.audioFile,
      image: image ?? this.image,
      artistId: artistId ?? this.artistId,
      albumId: albumId ?? this.albumId,
      audioDownload: audioDownload ?? this.audioDownload,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      longDescription: longDescription ?? this.longDescription,
      isrcCode: isrcCode ?? this.isrcCode,
      plays: plays ?? this.plays,
      isExplicit: isExplicit ?? this.isExplicit,
      isInstrumental: isInstrumental ?? this.isInstrumental,
      isNewRelease: isNewRelease ?? this.isNewRelease,
      copyright: copyright ?? this.copyright,
      publisher: publisher ?? this.publisher,
      category: category ?? this.category,
      artistName: artistName ?? this.artistName,
      producers: producers ?? this.producers,
      createdAt: createdAt ?? this.createdAt,
      copyrightDate: copyrightDate ?? this.copyrightDate,
      publisherDate: publisherDate ?? this.publisherDate,
    );
  }
}