// vinyl_model.dart

import 'apparel_model.dart';

class VinylCategory {
  final int id;
  final String name;
  final String slug;
  final String image;
  final String icon;

  VinylCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
    required this.icon,
  });

  factory VinylCategory.fromJson(Map<String, dynamic> json) {
    return VinylCategory(
      id: json['id'],
      name: json['name'],
      slug: json['slug'],
      image: json['image'],
      icon: json['icon'],
    );
  }
}

class VinylProduct {
  final int id;
  final String name;
  final String image;

  VinylProduct({
    required this.id,
    required this.name,
    required this.image,
  });

  factory VinylProduct.fromJson(Map<String, dynamic> json) {
    return VinylProduct(
      id: json['id'],
      name: json['name'],
      image: json['image'],
    );
  }
}

class VinylProductDetail {
  final int id;
  final String productType;
  final String name;
  final String sampleAudioFile;
  final double price;
  final String image;
  final String description;
  final String longDescription;
  final List<String> moreImages;
  final List<ProductSize> sizes;
  final List<ProductColor> colors;

  VinylProductDetail({
    required this.id,
    required this.productType,
    required this.name,
    required this.sampleAudioFile,
    required this.price,
    required this.image,
    required this.description,
    required this.longDescription,
    required this.moreImages,
    required this.sizes,
    required this.colors,
  });

  factory VinylProductDetail.fromJson(Map<String, dynamic> json) {
    return VinylProductDetail(
      id: json['product']['id'],
      productType: json['product']['product_type'],
      name: json['product']['name'],
      sampleAudioFile: json['product']['sample_audio_file'] ?? '',
      price: double.parse(json['product']['price'].toString()),
      image: json['product']['image'],
      description: json['product']['description'],
      longDescription: json['product']['long_description'] ?? '',
      moreImages: List<String>.from(json['product']['more_images'] ?? []),
      sizes: List<ProductSize>.from(
          (json['sizes'] ?? []).map((x) => ProductSize.fromJson(x))),
      colors: List<ProductColor>.from(
          (json['colors'] ?? []).map((x) => ProductColor.fromJson(x))),
    );
  }
}

class VinylResponse {
  final VinylCategory category;
  final List<VinylProduct> products;
  final String headerImage;

  VinylResponse({
    required this.category,
    required this.products,
    required this.headerImage,
  });

  factory VinylResponse.fromJson(Map<String, dynamic> json) {
    return VinylResponse(
      category: VinylCategory.fromJson(json['category']),
      products: List<VinylProduct>.from(
          json['product']['data'].map((x) => VinylProduct.fromJson(x))),
      headerImage: json['header_image'],
    );
  }
}