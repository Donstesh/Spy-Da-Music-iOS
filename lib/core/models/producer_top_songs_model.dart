// lib/features/producers/models/producer_top_songs_model.dart
import 'package:spyda_music/core/models/producer_model.dart';

class ProducerTopSongs {
  final String producerId;
  final String producerName;
  final String producerSlug;
  final String? producerImage;
  final List<ProducerSong> songs;

  ProducerTopSongs({
    required this.producerId,
    required this.producerName,
    required this.producerSlug,
    this.producerImage,
    required this.songs,
  });

  factory ProducerTopSongs.fromJson(Map<String, dynamic> json) {
    final producerData = json['producer'] ?? {};
    final musicData = json['music']?['data'] ?? [];

    return ProducerTopSongs(
      producerId: producerData['id'].toString(),
      producerName: producerData['name'] ?? 'Unknown Producer',
      producerSlug: producerData['slug'] ?? '',
      producerImage: producerData['image'],
      songs: List<ProducerSong>.from(
        musicData.map((song) => ProducerSong.fromJson(song)),
      ),
    );
  }
}

class ProducerSong {
  final String id;
  final String title;
  final String artist;
  final String? album;
  final String image;
  final String audioUrl;
  final int plays;
  final double price;
  final bool isExplicit;
  final bool isInstrumental;
  final bool isNewRelease;
  final List<Producer> producers;
  final SongCategory? category;
  final String? createdAt;

  ProducerSong({
    required this.id,
    required this.title,
    required this.artist,
    this.album,
    required this.image,
    required this.audioUrl,
    required this.plays,
    required this.price,
    required this.isExplicit,
    required this.isInstrumental,
    required this.isNewRelease,
    required this.producers,
    this.category,
    this.createdAt,
  });

  factory ProducerSong.fromJson(Map<String, dynamic> json) {
    return ProducerSong(
      id: json['id'].toString(),
      title: json['name'] ?? 'Unknown Track',
      artist: json['artist'] is Map ? json['artist']['name'] ?? 'Unknown Artist' : 'Unknown Artist',
      album: json['album'] is Map ? json['album']['name'] : null,
      image: json['image'] ?? '',
      audioUrl: json['audio_file'] ?? '',
      plays: int.tryParse(json['plays']?.toString() ?? '0') ?? 0,
      price: double.tryParse(json['price']?.toString() ?? '0.0') ?? 0.0,
      isExplicit: json['is_explicit'] == 1,
      isInstrumental: json['is_instrument'] == 1,
      isNewRelease: json['is_new_release'] == 1,
      producers: List<Producer>.from(
        (json['producers'] as List<dynamic>? ?? []).map((producer) => Producer.fromJson(producer)),
      ),
      category: json['category'] != null ? SongCategory.fromJson(json['category']) : null,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class SongCategory {
  final String id;
  final String name;
  final String slug;
  final String image;

  SongCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
  });

  factory SongCategory.fromJson(Map<String, dynamic> json) {
    return SongCategory(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
    );
  }
}