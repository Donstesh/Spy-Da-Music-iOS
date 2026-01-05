class NFT {
  final int id;
  final String name;
  final String link;
  final String image;

  NFT({
    required this.id,
    required this.name,
    required this.link,
    required this.image,
  });

  factory NFT.fromJson(Map<String, dynamic> json) {
    final rawImage = json['image']?.toString().trim() ?? '';
    final imageUrl = _fixImageUrl(rawImage);

    return NFT(
      id: json['id'],
      name: json['name'],
      link: json['link'] ?? '#',
      image: imageUrl,
    );
  }

  static String _fixImageUrl(String rawImage) {
    if (rawImage.isEmpty || rawImage.startsWith('file://') || rawImage.startsWith('/')) {
      return 'https://spy-damusic.com/images/placeholder.png';
    }

    if (rawImage.startsWith('http://') || rawImage.startsWith('https://')) {
      return rawImage;
    }

    // Handle relative path (like "listener/image.png")
    return 'https://spy-damusic.com/storage/$rawImage';
  }
}

class NFTsResponse {
  final List<NFT> nfts;
  final String headerImage;

  NFTsResponse({
    required this.nfts,
    required this.headerImage,
  });

  factory NFTsResponse.fromJson(Map<String, dynamic> json) {
    final rawHeader = json['header_image']?.toString().trim() ?? '';
    final headerImage = NFT._fixImageUrl(rawHeader);

    return NFTsResponse(
      nfts: (json['NFTs'] as List).map((item) => NFT.fromJson(item)).toList(),
      headerImage: headerImage,
    );
  }
}
