class ApparelCategory {
  final int id;
  final String name;
  final String slug;
  final String image;
  final String icon;

  ApparelCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
    required this.icon,
  });

  factory ApparelCategory.fromJson(Map<String, dynamic> json) {
    return ApparelCategory(
      id: json['id'],
      name: json['name'],
      slug: json['slug'],
      image: json['image'],
      icon: json['icon'],
    );
  }
}

class ApparelProduct {
  final int id;
  final String name;
  final String image;

  ApparelProduct({
    required this.id,
    required this.name,
    required this.image,
  });

  factory ApparelProduct.fromJson(Map<String, dynamic> json) {
    return ApparelProduct(
      id: json['id'],
      name: json['name'],
      image: json['image'],
    );
  }
}

class ApparelProductDetail {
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

  ApparelProductDetail({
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

  factory ApparelProductDetail.fromJson(Map<String, dynamic> json) {
    return ApparelProductDetail(
      id: json['product']['id'],
      productType: json['product']['product_type'],
      name: json['product']['name'],
      sampleAudioFile: json['product']['sample_audio_file'],
      price: double.parse(json['product']['price'].toString()),
      image: json['product']['image'],
      description: json['product']['description'],
      longDescription: json['product']['long_description'],
      moreImages: List<String>.from(json['product']['more_images'] ?? []),
      sizes: List<ProductSize>.from(
          json['sizes'].map((x) => ProductSize.fromJson(x))),
      colors: List<ProductColor>.from(
          json['colors'].map((x) => ProductColor.fromJson(x))),
    );
  }
}

class ProductSize {
  final int id;
  final String value;

  ProductSize({
    required this.id,
    required this.value,
  });

  factory ProductSize.fromJson(Map<String, dynamic> json) {
    return ProductSize(
      id: json['id'],
      value: json['list_value'],
    );
  }
}

class ProductColor {
  final int id;
  final String value;

  ProductColor({
    required this.id,
    required this.value,
  });

  factory ProductColor.fromJson(Map<String, dynamic> json) {
    return ProductColor(
      id: json['id'],
      value: json['list_value'],
    );
  }
}

class ApparelResponse {
  final ApparelCategory category;
  final List<ApparelProduct> products;
  final String headerImage;

  ApparelResponse({
    required this.category,
    required this.products,
    required this.headerImage,
  });

  factory ApparelResponse.fromJson(Map<String, dynamic> json) {
    return ApparelResponse(
      category: ApparelCategory.fromJson(json['category']),
      products: List<ApparelProduct>.from(
          json['product']['data'].map((x) => ApparelProduct.fromJson(x))),
      headerImage: json['header_image'],
    );
  }
}