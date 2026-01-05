// promotional_model.dart

import 'apparel_model.dart';

class PromotionalCategory {
  final int id;
  final String name;
  final String slug;
  final String image;
  final String icon;

  PromotionalCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
    required this.icon,
  });

  factory PromotionalCategory.fromJson(Map<String, dynamic> json) {
    return PromotionalCategory(
      id: json['id'],
      name: json['name'],
      slug: json['slug'],
      image: json['image'],
      icon: json['icon'],
    );
  }
}

class PromotionalProduct {
  final int id;
  final String name;
  final String image;

  PromotionalProduct({
    required this.id,
    required this.name,
    required this.image,
  });

  factory PromotionalProduct.fromJson(Map<String, dynamic> json) {
    return PromotionalProduct(
      id: json['id'],
      name: json['name'],
      image: json['image'],
    );
  }
}

class PromotionalProductDetail {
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

  PromotionalProductDetail({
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

  factory PromotionalProductDetail.fromJson(Map<String, dynamic> json) {
    return PromotionalProductDetail(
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

class PromotionalResponse {
  final PromotionalCategory category;
  final List<PromotionalProduct> products;
  final String headerImage;

  PromotionalResponse({
    required this.category,
    required this.products,
    required this.headerImage,
  });

  factory PromotionalResponse.fromJson(Map<String, dynamic> json) {
    return PromotionalResponse(
      category: PromotionalCategory.fromJson(json['category']),
      products: List<PromotionalProduct>.from(
          json['product']['data'].map((x) => PromotionalProduct.fromJson(x))),
      headerImage: json['header_image'],
    );
  }
}