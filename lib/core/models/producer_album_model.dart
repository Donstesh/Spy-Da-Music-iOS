// lib/features/producers/models/producer_album_model.dart
class ProducerAlbum {
  final int id;
  final String name;
  final String slug;
  final String image;

  ProducerAlbum({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
  });

  factory ProducerAlbum.fromJson(Map<String, dynamic> json) {
    return ProducerAlbum(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
    );
  }
}