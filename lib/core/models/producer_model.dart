// lib/core/models/producer_model.dart
class Producer {
  final int id;
  final String name;
  final String slug;
  final String image;

  Producer({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
  });

  factory Producer.fromJson(Map<String, dynamic> json) {
    return Producer(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
    );
  }

  bool get hasImage => image.isNotEmpty;
}