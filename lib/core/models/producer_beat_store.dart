import 'dart:convert';

class ProducerBeatStoreResponse {
  final int code;
  final ProducerBeatStoreData data;
  final String message;

  ProducerBeatStoreResponse({
    required this.code,
    required this.data,
    required this.message,
  });

  factory ProducerBeatStoreResponse.fromJson(Map<String, dynamic> json) {
    return ProducerBeatStoreResponse(
      code: json['code'] ?? 0,
      data: ProducerBeatStoreData.fromJson(json['data'] ?? {}),
      message: json['message'] ?? '',
    );
  }
}

class ProducerBeatStoreData {
  final ProducerBeatStore beatStore;

  ProducerBeatStoreData({
    required this.beatStore,
  });

  factory ProducerBeatStoreData.fromJson(Map<String, dynamic> json) {
    return ProducerBeatStoreData(
      beatStore: ProducerBeatStore.fromJson(json['beat_store'] ?? {}),
    );
  }
}

class ProducerBeatStore {
  final int currentPage;
  final List<ProducerBeatStoreItem> data;
  final String firstPageUrl;
  final int from;
  final int lastPage;
  final String lastPageUrl;
  final List<dynamic> links;
  final String? nextPageUrl;
  final String path;
  final int perPage;
  final String? prevPageUrl;
  final int to;
  final int total;

  ProducerBeatStore({
    required this.currentPage,
    required this.data,
    required this.firstPageUrl,
    required this.from,
    required this.lastPage,
    required this.lastPageUrl,
    required this.links,
    this.nextPageUrl,
    required this.path,
    required this.perPage,
    this.prevPageUrl,
    required this.to,
    required this.total,
  });

  factory ProducerBeatStore.fromJson(Map<String, dynamic> json) {
    return ProducerBeatStore(
      currentPage: json['current_page'] ?? 0,
      data: (json['data'] as List<dynamic>? ?? [])
          .map((item) => ProducerBeatStoreItem.fromJson(item))
          .toList(),
      firstPageUrl: json['first_page_url'] ?? '',
      from: json['from'] ?? 0,
      lastPage: json['last_page'] ?? 0,
      lastPageUrl: json['last_page_url'] ?? '',
      links: json['links'] ?? [],
      nextPageUrl: json['next_page_url'],
      path: json['path'] ?? '',
      perPage: json['per_page'] ?? 0,
      prevPageUrl: json['prev_page_url'],
      to: json['to'] ?? 0,
      total: json['total'] ?? 0,
    );
  }
}

class ProducerBeatStoreItem {
  final int id;
  final String name;
  final String image;
  final String categoryName;
  final List<int> licences;
  final String audioFile;
  final List<ProducerBeatStoreLicence> licenceData;
  final String dataAudio;
  final String dcId;

  ProducerBeatStoreItem({
    required this.id,
    required this.name,
    required this.image,
    required this.categoryName,
    required this.licences,
    required this.audioFile,
    required this.licenceData,
    required this.dataAudio,
    required this.dcId,
  });

  factory ProducerBeatStoreItem.fromJson(Map<String, dynamic> json) {
    return ProducerBeatStoreItem(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      image: json['image'] ?? '',
      categoryName: json['category_name'] ?? '',
      licences: _parseLicences(json['licences']),
      audioFile: json['audio_file'] ?? '',
      licenceData: (json['licence_data'] as List<dynamic>? ?? [])
          .map((licence) => ProducerBeatStoreLicence.fromJson(licence))
          .toList(),
      dataAudio: json['dataAudio'] ?? '',
      dcId: json['dcId'] ?? '',
    );
  }

  static List<int> _parseLicences(dynamic licences) {
    if (licences is String) {
      try {
        final parsed = json.decode(licences) as List<dynamic>;
        return parsed.map((e) => int.tryParse(e.toString()) ?? 0).toList();
      } catch (e) {
        return [];
      }
    } else if (licences is List<dynamic>) {
      return licences.map((e) => int.tryParse(e.toString()) ?? 0).toList();
    }
    return [];
  }
}

class ProducerBeatStoreLicence {
  final int id;
  final String name;
  final double price;
  final String formattedUserRights;

  ProducerBeatStoreLicence({
    required this.id,
    required this.name,
    required this.price,
    required this.formattedUserRights,
  });

  factory ProducerBeatStoreLicence.fromJson(Map<String, dynamic> json) {
    return ProducerBeatStoreLicence(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      formattedUserRights: _getFormattedUserRights(json['name'] ?? ''),
    );
  }

  static String _getFormattedUserRights(String licenceName) {
    switch (licenceName.toLowerCase()) {
      case 'basic mp3 lease':
        return 'MP3 format, non-exclusive rights, limited distribution';
      case 'wav lease':
        return 'WAV format, non-exclusive rights, better quality';
      case 'premium lease':
        return 'WAV + MP3, non-exclusive, extended rights';
      case 'unlimited lease no tv':
        return 'Unlimited distribution, no TV/radio';
      case 'unlimited lease w/tv':
        return 'Unlimited distribution including TV/radio';
      case 'exclusive lease':
        return 'Exclusive rights, full ownership';
      default:
        return 'Standard licensing terms apply';
    }
  }
}