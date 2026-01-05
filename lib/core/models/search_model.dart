class SearchResponse {
  final String query;
  final List<Artist> artists;
  final List<Track> tracks;
  final List<Album> albums;

  SearchResponse({
    required this.query,
    required this.artists,
    required this.tracks,
    required this.albums,
  });

  factory SearchResponse.fromJson(Map<String, dynamic> json) {
    return SearchResponse(
      query: json['query'] ?? '',
      artists: (json['artists'] as List<dynamic>?)
          ?.map((artist) => Artist.fromJson(artist))
          .toList() ??
          [],
      tracks: (json['tracks'] as List<dynamic>?)
          ?.map((track) => Track.fromJson(track))
          .toList() ??
          [],
      albums: (json['albums'] as List<dynamic>?)
          ?.map((album) => Album.fromJson(album))
          .toList() ??
          [],
    );
  }
}

class Artist {
  final int id;
  final String name;
  final String slug;
  final String image;

  Artist({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
  });

  factory Artist.fromJson(Map<String, dynamic> json) {
    return Artist(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
    );
  }
}

class Track {
  final int id;
  final String name;
  final double price;
  final String audioFile;
  final String audioDownload;
  final String image;

  Track({
    required this.id,
    required this.name,
    required this.price,
    required this.audioFile,
    required this.audioDownload,
    required this.image,
  });

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      audioFile: json['audio_file'] ?? '',
      audioDownload: json['audio_download'] ?? '',
      image: json['image'] ?? '',
    );
  }
}

class Album {
  final int id;
  final String name;
  final String slug;
  final String image;

  Album({
    required this.id,
    required this.name,
    required this.slug,
    required this.image,
  });

  factory Album.fromJson(Map<String, dynamic> json) {
    return Album(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
    );
  }
}