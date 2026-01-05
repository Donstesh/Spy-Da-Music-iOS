import 'dart:convert';

class BeatStoreResponse {
  final ProductList product;
  final String headerImage;

  BeatStoreResponse({required this.product, required this.headerImage});

  factory BeatStoreResponse.fromJson(Map<String, dynamic> json) {
    return BeatStoreResponse(
      product: ProductList.fromJson(json['product']),
      headerImage: json['header_image'],
    );
  }
}

class ProductList {
  final int currentPage;
  final List<BeatStoreProduct> data;
  final int? from;
  final int lastPage;
  final String? nextPageUrl;
  final String path;
  final int perPage;
  final String? prevPageUrl;
  final int? to;
  final int total;

  ProductList({
    required this.currentPage,
    required this.data,
    this.from,
    required this.lastPage,
    this.nextPageUrl,
    required this.path,
    required this.perPage,
    this.prevPageUrl,
    this.to,
    required this.total,
  });

  factory ProductList.fromJson(Map<String, dynamic> json) {
    return ProductList(
      currentPage: json['current_page'],
      data: (json['data'] as List)
          .map((product) => BeatStoreProduct.fromJson(product))
          .toList(),
      from: json['from'],
      lastPage: json['last_page'],
      nextPageUrl: json['next_page_url'],
      path: json['path'],
      perPage: json['per_page'],
      prevPageUrl: json['prev_page_url'],
      to: json['to'],
      total: json['total'],
    );
  }
}

class BeatStoreProduct {
  final int id;
  final String name;
  final String image;
  final String categoryName;
  final String audioFile;
  final List<Licence> licences;
  final String dcId;

  BeatStoreProduct({
    required this.id,
    required this.name,
    required this.image,
    required this.categoryName,
    required this.audioFile,
    required this.licences,
    required this.dcId,
  });

  factory BeatStoreProduct.fromJson(Map<String, dynamic> json) {
    final licenceIds = (jsonDecode(json['licences']) as List).map((id) => id.toString()).toList();
    final licenceData = (json['licence_data'] as List);

    // Filter out any licence IDs that don't exist in licence_data
    final validLicences = licenceIds.map((id) {
      try {
        return licenceData.firstWhere((licence) => licence['id'].toString() == id);
      } catch (e) {
        return null; // Return null for non-existent licences
      }
    }).where((licence) => licence != null).toList();

    return BeatStoreProduct(
      id: json['id'],
      name: json['name'],
      image: json['image'],
      categoryName: json['category_name'],
      audioFile: json['audio_file'],
      licences: validLicences.map((licence) => Licence.fromJson(licence!)).toList(),
      dcId: json['dcId'],
    );
  }
}

class Licence {
  final int id;
  final String name;
  final double price;
  final String type;
  final Map<String, dynamic> userRights;

  Licence({
    required this.id,
    required this.name,
    required this.price,
    required this.type,
    required this.userRights,
  });

  factory Licence.fromJson(Map<String, dynamic> json) {
    return Licence(
      id: json['id'] as int? ?? 0, // Handle null id
      name: json['name'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      type: json['type'] as String? ?? '',
      userRights: json['user_rights'] is String
          ? jsonDecode(json['user_rights']) as Map<String, dynamic>
          : (json['user_rights'] as Map<String, dynamic>?) ?? {},
    );
  }

  // Helper method to format user rights for display
  String get formattedUserRights {
    return userRights.entries
        .map((e) => '• ${e.value}')
        .join('\n');
  }
}
class BeatStoreCategory {
  final int id;
  final String name;
  final String image;

  BeatStoreCategory({
    required this.id,
    required this.name,
    required this.image,
  });

  factory BeatStoreCategory.fromJson(Map<String, dynamic> json) {
    return BeatStoreCategory(
      id: json['id'],
      name: json['name'],
      image: json['image'],
    );
  }
}

class BeatStoreProductDetail {
  final int id;
  final String name;
  final String image;
  final String categoryName;
  final String description;
  final String audioFile;
  final List<Licence> licences;

  BeatStoreProductDetail({
    required this.id,
    required this.name,
    required this.image,
    required this.categoryName,
    required this.description,
    required this.audioFile,
    required this.licences,
  });

  factory BeatStoreProductDetail.fromJson(Map<String, dynamic> json) {
    return BeatStoreProductDetail(
      id: json['id'] ?? 0, // Provide default value
      name: json['name'] ?? '',
      image: json['image'] ?? '',
      categoryName: json['category_name'] ?? '',
      description: json['description'] ?? '',
      audioFile: json['audio_file'] ?? '',
      licences: (json['licences'] as List?)
          ?.map((licence) => Licence.fromJson(licence))
          .toList() ??
          [], // Handle null licences
    );
  }
}