// services/api_service.dart
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';

// Models imports (grouped by domain)
import '../core/models/auth_settings_model.dart';
import '../core/models/user_model.dart';
import '../core/models/profile_model.dart';
import '../core/models/subscription_model.dart';
import '../core/models/package_model.dart';

// Music domain models
import '../core/models/singles_model.dart';
import '../core/models/album_model.dart' as album_model;
import '../core/models/artist_model.dart' as artist_model;
import '../core/models/song_model.dart';
import '../core/models/playlist_model.dart';
import '../core/models/favourite_music_model.dart';
import '../core/models/history_model.dart';
import '../core/models/new_release_model.dart';
import '../core/models/search_model.dart';
import '../core/models/browse_category_model.dart';

// Store domain models
import '../core/models/beat_store_response.dart';
import '../core/models/producer_beat_store.dart';
import '../core/models/apparel_model.dart';
import '../core/models/vinyl_model.dart';
import '../core/models/nft_model.dart';
import '../core/models/order_model.dart';
import '../core/models/promotional_model.dart';
import '../core/models/video_model.dart';

import 'auth_service.dart';

class ApiService {
  // Constants
  static const String baseUrl = 'https://spy-damusic.com/api';
  static const String authBaseUrl = '$baseUrl/auth';

  // Dio instance for advanced HTTP operations
  final Dio _dio = Dio();

  // Constructor with interceptors
  ApiService() {
    _setupInterceptors();
  }

  // ================================
  // HEADER & TOKEN MANAGEMENT
  // ================================

  Future<String?> _getTokenSafely() async {
    try {
      return await AuthService.getToken();
    } catch (e) {
      if (e.toString().contains('BadPaddingException')) {
        await AuthService.clearAuthData();
      }
      return null;
    }
  }

  Future<Map<String, String>> getHeaders({bool forAudio = false}) async {
    final token = await _getTokenSafely();
    return {
      if (!forAudio) 'Content-Type': 'application/json',
      'Accept': forAudio ? 'audio/*' : 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      'User-Agent': 'SpyDaMusic/1.0',
    };
  }

  void _setupInterceptors() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _getTokenSafely();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        debugPrint('🌐 API Request: ${options.method} ${options.uri}');
        return handler.next(options);
      },
      onError: (error, handler) async {
        debugPrint('❌ API Error: ${error.message}');
        if (error.response?.statusCode == 401) {
          await AuthService.clearAuthData();
        }
        return handler.next(error);
      },
    ));
  }

  // ================================
  // AUTHENTICATION ENDPOINTS
  // ================================

  Future<AuthSettings> getAuthSettings() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth_setting'),
        headers: await getHeaders(),
      );

      // Try different decoding methods
      Map<String, dynamic> jsonResponse;

      try {
        // Method 1: Try direct JSON decode
        jsonResponse = jsonDecode(response.body);
      } catch (e) {

        // Method 2: Try with utf8.decode
        try {
          jsonResponse = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (e2) {

          // Method 3: Clean the response string
          final cleanedBody = response.body.trim();
          if (cleanedBody.startsWith('\uFEFF')) {
            // Remove BOM if present
            final bodyWithoutBOM = cleanedBody.substring(1);
            jsonResponse = jsonDecode(bodyWithoutBOM);
          } else {
            throw 'Failed to decode response: $e2';
          }
        }
      }

      if (response.statusCode == 200) {
        if (jsonResponse.containsKey('data')) {
          return AuthSettings.fromJson(jsonResponse['data'] ?? {});
        } else {
          // If no 'data' key, try to parse directly
          return AuthSettings.fromJson(jsonResponse);
        }
      } else {
        throw 'Failed to fetch registration settings. Status: ${response.statusCode}, Body: ${response.body}';
      }
    } on FormatException catch (e) {
      throw 'Invalid server response format. Please check API response.';
    } on http.ClientException catch (e) {
      throw 'Network error. Please check your connection.';
    } catch (e) {
      throw 'Failed to fetch registration settings: ${e.toString()}';
    }
  }
// Update the register method to remove the hardcoded message check
  Future<LoginResponse> register({
    required String firstName,
    required String lastName,
    required String userName,
    required String email,
    required String password,
    required String listenerType,
  }) async {
    try {
      final registrationData = {
        'firstName': firstName,
        'lastName': lastName,
        'userName': userName,
        'email': email,
        'password': password,
        'listener_type': listenerType,
      };

      final response = await http.post(
        Uri.parse('$authBaseUrl/register'),
        headers: await getHeaders(),
        body: jsonEncode(registrationData),
      );

      final jsonResponse = jsonDecode(utf8.decode(response.bodyBytes));

      // Handle validation errors (check if there are errors in response)
      if (jsonResponse['errors'] != null) {
        final errors = jsonResponse['errors'] ?? {};
        final validationErrorMessage = errors.isNotEmpty
            ? errors.values.first.join('\n')
            : 'Validation failed';
        throw validationErrorMessage;
      }

      final responseCode = jsonResponse['code'];
      final message = jsonResponse['message']?.toString() ?? '';

      // Handle error codes from response body
      if (responseCode != null && responseCode != 200) {
        final errorMsg = message.isNotEmpty
            ? message
            : 'Registration failed (Code: $responseCode)';
        throw errorMsg;
      }

      // Success case - only if we have a success message or proper success structure
      if (message != null && message.contains('Email sent to register email')) {
        return LoginResponse(
          user: null,
          accessToken: '',
          tokenType: 'Bearer',
        );
      }

      // If we get here but no success message, check if it's actually an error
      if (message != null && message.isNotEmpty && !message.contains('success')) {
        throw message;
      }

      // Default success case
      return LoginResponse(
        user: null,
        accessToken: '',
        tokenType: 'Bearer',
      );

    } on FormatException {
      throw 'Invalid server response format';
    } on http.ClientException {
      throw 'Network error. Please check your connection';
    } catch (e) {
      throw e.toString();
    }
  }

  Future<LoginResponse> login(String email, String password) async {
    try {
      final headers = await getHeaders();
      final response = await http.post(
        Uri.parse('$authBaseUrl/login'),
        headers: headers,
        body: jsonEncode({'email': email, 'password': password}),
      );

      final responseBody = utf8.decode(response.bodyBytes);
      final dynamic decodedResponse = jsonDecode(responseBody);

      if (decodedResponse is Map && decodedResponse['code'] != 200) {
        final errorMessage = decodedResponse['message']?.toString() ??
            'Login failed (Code ${decodedResponse['code']})';
        throw Exception(errorMessage);
      }

      if (response.statusCode != 200) {
        throw Exception('Login failed (HTTP ${response.statusCode})');
      }

      if (decodedResponse is! Map) {
        throw Exception('Server returned unexpected response format');
      }

      final jsonResponse = decodedResponse as Map<String, dynamic>;

      if (jsonResponse['data'] is! Map) {
        if (jsonResponse['code'] == 200) {
          return LoginResponse(
            accessToken: '',
            tokenType: 'Bearer',
          );
        }
        throw Exception('Invalid data format in server response');
      }

      final responseData = jsonResponse['data'] as Map<String, dynamic>;
      final accessToken = responseData['access_token']?.toString();

      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('No access token received');
      }

      await AuthService.saveAuthData(
        token: accessToken,
        userData: responseData['user'] is Map
            ? responseData['user'] as Map<String, dynamic>
            : {},
        refreshToken: responseData['refresh_token']?.toString() ?? '',
      );

      return LoginResponse.fromJson(jsonResponse);
    } on FormatException {
      throw Exception('Invalid server response format');
    } on http.ClientException {
      throw Exception('Network error. Please check your connection');
    } catch (e) {
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      final response = await http.get(
        Uri.parse('$authBaseUrl/logout'),
        headers: await getHeaders(),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _parseErrorMessage(response);
      }

      // Clear auth data first
      await AuthService.clearAuthData();

      // Stop music playback and clear notifications
      _stopMusicPlayback();

    } on FormatException {
      throw 'Invalid server response format during logout';
    } on http.ClientException {
      throw 'Network error during logout. Please check your connection';
    } catch (e) {
      rethrow;
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/change-password'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer ${await AuthService.getToken()}',
        },
        body: jsonEncode({
          'old_password': oldPassword,
          'new_password': newPassword,
          'password_confirmation': newPassword,
        }),
      );

      final jsonResponse = jsonDecode(utf8.decode(response.bodyBytes));

      if (response.statusCode == 422) {
        final errors = jsonResponse['errors'] ?? {};
        final errorMessage = errors.isNotEmpty
            ? errors.values.first.join('\n')
            : 'Validation failed';
        throw errorMessage;
      }

      if (response.statusCode != 200) {
        throw jsonResponse['message'] ??
            jsonResponse['error'] ??
            'Failed to change password (${response.statusCode})';
      }
    } on FormatException {
      throw 'Invalid server response format';
    } on http.ClientException {
      throw 'Network error. Please check your connection';
    } catch (e) {
      throw e.toString();
    }
  }

  static Future<Map<String, dynamic>> forgotPassword(String email) async {
    final url = Uri.parse('$baseUrl/password/forgot-password');
    try {
      final response = await http.post(
        url,
        body: {'email': email},
      );
      final responseData = json.decode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': responseData['message'] ?? 'Password reset link sent successfully',
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'Something went wrong',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to connect to the server. Please check your internet connection.',
      };
    }
  }

  // ================================
  // USER PROFILE & ACCOUNT
  // ================================

  Future<ProfileResponse> getProfile() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/account'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          throw Exception('Empty response received');
        }

        final jsonResponse = json.decode(responseBody);
        if (jsonResponse is! Map<String, dynamic>) {
          throw Exception('Invalid response format');
        }

        return ProfileResponse.fromJson(jsonResponse);
      } else {
        throw Exception('Failed to load profile: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to load profile: $e');
    }
  }

  Future<SubscriptionResponse> getSubscription() async {
    final response = await http.get(
      Uri.parse('$baseUrl/user'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return SubscriptionResponse.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load subscription data');
    }
  }

  Future<ProfileResponse> updateProfile({
    required Map<String, dynamic> data,
    File? profileImage,
  }) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/account-update'),
      );

      // Add headers
      final headers = await getHeaders();
      request.headers.addAll(headers);

      // Add fields
      data.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });

      // Add image if exists
      if (profileImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            profileImage.path,
          ),
        );
      }

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      final dynamic jsonResponse = json.decode(responseData);

      if (response.statusCode == 200) {
        // Handle different response formats
        if (jsonResponse is Map<String, dynamic>) {
          return ProfileResponse.fromJson(jsonResponse);
        }
        else if (jsonResponse is List) {
          // Handle array response - find first valid profile
          for (var item in jsonResponse) {
            if (item is Map<String, dynamic>) {
              try {
                // Try standard format first
                if (item.containsKey('data') && item.containsKey('code')) {
                  return ProfileResponse.fromJson(item);
                }
                // Try alternative format if exists
                else if (item.containsKey('profile')) {
                  return ProfileResponse.fromJson(item['profile']);
                }
              } catch (e) {
                continue;
              }
            }
          }
          throw Exception('No valid profile format found in array response');
        }
        else {
          throw Exception('Unexpected response format: ${jsonResponse.runtimeType}');
        }
      } else {
        throw Exception('Failed to update profile: ${response.statusCode} - $responseData');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteAccount({required String reason}) async {
    try {
      // Validate reason is not empty
      if (reason.isEmpty) {
        throw Exception('Reason is required');
      }

      // Validate reason length (max 500 characters as per Laravel validation)
      if (reason.length > 500) {
        throw Exception('Reason must be less than 500 characters');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/account-delete'),
      );

      request.headers.addAll(await getHeaders());

      // Add reason to the request (required field)
      request.fields['reason'] = reason;

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      final jsonResponse = json.decode(responseData);

      if (response.statusCode == 200) {
        if (jsonResponse['code'] != 200) {
          throw Exception(jsonResponse['message'] ?? 'Failed to delete account');
        }
      } else {
        throw Exception('Failed to delete account: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }
  // ================================
  // MUSIC - GENRES, LABELS, PRODUCERS
  // ================================

  Future<List<dynamic>> fetchGenres() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/genre'),
      headers: await getHeaders(),
    );
    return _parseMusicResponse(response);
  }

  Future<Map<String, dynamic>> fetchGenreDetail(String slug) async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/genre/detail/$slug'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      return jsonData; // Return the entire JSON response
    } else {
      throw Exception('Failed to load genre details');
    }
  }

  Future<List<dynamic>> fetchLabels() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/label'),
      headers: await getHeaders(),
    );
    return _parseMusicResponse(response);
  }

  Future<Map<String, dynamic>> fetchLabelDetail(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/label/detail/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load label details');
    }
  }

  Future<Map<String, dynamic>> fetchProducers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/producer'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load producers');
    }
  }

  Future<Map<String, dynamic>> fetchProducerDetail(String slug) async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/producer/detail/$slug'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load producer details');
    }
  }

  Future<ProducerBeatStoreResponse> fetchProducerBeatStore(String slug) async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/producer/detail/$slug/beat-store'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      return ProducerBeatStoreResponse.fromJson(jsonResponse);
    } else {
      throw Exception('Failed to load beat store');
    }
  }

  Future<ProducerBeatStoreItem> fetchProducerBeatStoreDetail(int productId, String slug) async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/producer/detail/$slug/beat-store'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      final producerResponse = ProducerBeatStoreResponse.fromJson(jsonResponse);

      // Find the specific product by ID
      final product = producerResponse.data.beatStore.data.firstWhere(
            (item) => item.id == productId,
        orElse: () => throw Exception('Product not found'),
      );

      return product;
    } else {
      throw Exception('Failed to load beat store product details');
    }
  }

  Future<Map<String, dynamic>> fetchProducerAlbums(String slug) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/music/producer/detail/$slug/album'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded;
      } else if (response.statusCode == 404) {
        return {'data': []};
      } else if (response.statusCode == 401) {
        throw Exception('Authentication required');
      } else {
        throw Exception('Failed to load producer albums: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ================================
  // MUSIC - ARTISTS
  // ================================

  Future<List<dynamic>> fetchArtists() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/artist'),
      headers: await getHeaders(),
    );
    return _parseMusicResponse(response);
  }

  Future<List<dynamic>> fetchFeaturedArtists() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/artist/featured'),
      headers: await getHeaders(),
    );
    return _parseMusicResponse(response);
  }

  Future<Map<String, dynamic>> fetchArtistDetail(dynamic identifier) async {
    try {
      final url = Uri.parse('$baseUrl/music/artist/detail/$identifier');
      final response = await http.get(url, headers: await getHeaders());

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['code'] != 200) {
          throw Exception(jsonResponse['message'] ?? 'Artist not found');
        }

        return jsonResponse;
      } else {
        throw Exception('Failed to load artist: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<artist_model.Artist?> fetchArtistById(int artistId) async {
    try {
      final url = Uri.parse('$baseUrl/music/artist/detail-by-id/$artistId');
      final response = await http.get(url, headers: await getHeaders());

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['code'] == 200) {
          return artist_model.Artist.fromJson(jsonResponse['data']['artist']);
        } else {
          return null;
        }
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  // ================================
  // MUSIC - ALBUMS
  // ================================

  Future<List<album_model.Album>> fetchAlbums() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/album'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to load albums');
      }

      final albumsData = jsonResponse['data']['albums'] as List;
      return albumsData.map((albumJson) => album_model.Album.fromJson(albumJson)).toList();
    } else {
      throw Exception('Failed to load albums: ${response.statusCode}');
    }
  }

  Future<album_model.Album> fetchAlbumDetail(String slug) async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/album/detail/$slug'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Album not found');
      }

      final albumData = jsonResponse['data']['album'] as Map<String, dynamic>;
      final songsData = jsonResponse['data']['music']['data'] as List;

      final songs = songsData.map((songJson) => Song.fromJson(songJson)).toList();
      return album_model.Album.fromJson(albumData, songs: songs);
    } else {
      throw Exception('Failed to load album: ${response.statusCode}');
    }
  }

  // ================================
  // MUSIC - SONGS & SINGLES
  // ================================

  Future<List<SinglesModel>> fetchSongs() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/single-list'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to load songs');
      }

      final songsData = jsonResponse['data']['music']['data'] as List;
      return songsData.map((songJson) => SinglesModel.fromJson(songJson)).toList();
    } else {
      throw Exception('Failed to load songs: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> fetchSongDetails(int songId) async {
    try {
      final url = Uri.parse('$baseUrl/music/get-info/$songId');
      final response = await http.get(url, headers: await getHeaders());

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['code'] != 200) {
          throw Exception(jsonResponse['message'] ?? 'Song not found');
        }

        return jsonResponse;
      } else {
        throw Exception('Failed to load song: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ================================
  // MUSIC - BROWSE & DISCOVERY
  // ================================

  Future<List<BrowseCategory>> fetchBrowseCategories() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/browse'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      final categories = (jsonData['data']['categories'] as List)
          .map((categoryJson) => BrowseCategory.fromJson(categoryJson))
          .toList();
      return categories;
    } else {
      throw Exception('Failed to load browse categories');
    }
  }

  Future<BrowseCategory> fetchBrowseCategoryDetail(String slug) async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/browse/detail/$slug'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      return BrowseCategory.fromJson(jsonData['data']);
    } else {
      throw Exception('Failed to load browse category details');
    }
  }

  Future<List<NewRelease>> fetchNewReleases() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/new-release'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      final releases = (jsonData['data']['music']['data'] as List)
          .map((releaseJson) => NewRelease.fromJson(releaseJson))
          .toList();
      return releases;
    } else {
      throw Exception('Failed to load new releases');
    }
  }

  Future<List<dynamic>> fetchBrowseMusic() async {
    final response = await http.get(
      Uri.parse('$baseUrl/music/browse'),
      headers: await getHeaders(),
    );
    return _parseMusicResponse(response);
  }

  Future<Map<String, dynamic>> fetchBrowseMusicDetails(dynamic identifier) async {
    try {
      final url = Uri.parse('$baseUrl/music/browse/detail/$identifier');
      final response = await http.get(url, headers: await getHeaders());

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['code'] != 200) {
          throw Exception(jsonResponse['message'] ?? 'Browse category not found');
        }

        return jsonResponse;
      } else {
        throw Exception('Failed to load browse category: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ================================
  // MUSIC - PLAYLISTS
  // ================================

  Future<List<Playlist>> fetchPlaylists() async {
    final response = await http.get(
      Uri.parse('$baseUrl/playlist'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to load playlists');
      }

      final playlistsData = jsonResponse['data']['playlists'] as List;
      return playlistsData.map((playlistJson) => Playlist.fromJson(playlistJson)).toList();
    } else {
      throw Exception('Failed to load playlists: ${response.statusCode}');
    }
  }

  Future<PlaylistDetail> fetchPlaylistDetail(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/playlist/detail/$id'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Playlist not found');
      }

      final playlistData = jsonResponse['data']['playlist'] as Map<String, dynamic>;
      final songsData = jsonResponse['data']['music'] as List;

      return PlaylistDetail.fromJson({
        ...playlistData,
        'music': songsData,
      });
    } else {
      throw Exception('Failed to load playlist: ${response.statusCode}');
    }
  }

  Future<void> createPlaylist({
    required String name,
    String? imagePath,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/playlist/add'),
    );

    request.headers.addAll(await getHeaders());

    request.fields['name'] = name;

    if (imagePath != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        imagePath,
      ));
    }

    final response = await request.send();
    final responseData = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(responseData);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to create playlist');
      }
    } else {
      throw Exception('Failed to create playlist: ${response.statusCode}');
    }
  }

  Future<void> addSongToPlaylist({
    required String playlistId,
    required String musicId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/playlist/music/add/$playlistId/$musicId'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to add song to playlist');
      }
    } else {
      throw Exception('Failed to add song to playlist: ${response.statusCode}');
    }
  }

  Future<void> removeSongFromPlaylist({
    required String playlistId,
    required String musicId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/playlist/music/delete/$playlistId/$musicId'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to remove song from playlist');
      }
    } else {
      throw Exception('Failed to remove song from playlist: ${response.statusCode}');
    }
  }

  Future<void> deletePlaylist(String playlistId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/playlist/delete/$playlistId'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to delete playlist');
      }
    } else {
      throw Exception('Failed to delete playlist: ${response.statusCode}');
    }
  }

  Future<List<Playlist>> fetchUserPlaylists() async {
    final response = await http.get(
      Uri.parse('$baseUrl/playlist'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to load playlists');
      }

      final playlistsData = jsonResponse['data']['playlists'] as List;
      return playlistsData.map((playlistJson) => Playlist.fromJson(playlistJson)).toList();
    } else {
      throw Exception('Failed to load playlists: ${response.statusCode}');
    }
  }

  // ================================
  // MUSIC - FAVORITES & HISTORY
  // ================================

  Future<FavouriteResponse> fetchFavourites() async {
    final response = await http.get(
      Uri.parse('$baseUrl/favourite'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to load favourites');
      }

      // Handle null data field
      final data = jsonResponse['data'];
      if (data == null) {
        return FavouriteResponse(favouriteMusic: [], headerImage: '');
      }

      return FavouriteResponse.fromJson(data);
    } else {
      throw Exception('Failed to load favourites: ${response.statusCode}');
    }
  }

  Future<void> addToFavorites(int musicId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/favourite/add/$musicId'),
      headers: await getHeaders(),
    );

    if (response.statusCode != 200) {
      final jsonResponse = json.decode(response.body);
      throw Exception(jsonResponse['message'] ?? 'Failed to add to favorites');
    }
  }

  Future<void> deleteFavourite(int musicId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/favourite/delete/$musicId'),
      headers: await getHeaders(),
    );

    if (response.statusCode != 200) {
      final jsonResponse = json.decode(response.body);
      throw Exception(jsonResponse['message'] ?? 'Failed to delete favourite');
    }
  }

  Future<List<HistoryItem>> fetchHistory() async {
    try {
      final url = Uri.parse('$baseUrl/music/history');
      final response = await http.get(url, headers: await getHeaders());

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['code'] == 200) {
          final historyData = jsonResponse['data']['music_history']['data'] as List;
          return historyData.map((item) => HistoryItem.fromJson(item)).toList();
        } else {
          throw Exception(jsonResponse['message'] ?? 'Failed to load history');
        }
      } else {
        throw Exception('Failed to load history: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ================================
  // VIDEOS & NFTs
  // ================================

  Future<List<Video>> fetchVideos() async {
    final response = await http.get(
      Uri.parse('$baseUrl/videos'),
      headers: await getHeaders(),
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['code'] != 200) {
        throw Exception(jsonResponse['message'] ?? 'Failed to load videos');
      }

      final videosData = jsonResponse['data']['videos'] as List;
      return videosData.map((videoJson) => Video.fromJson(videoJson)).toList();
    } else {
      throw Exception('Failed to load videos: ${response.statusCode}');
    }
  }

  Future<NFTsResponse> fetchNFTs() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/nft'),
        headers: await getHeaders(),
      );

      final contentType = response.headers['content-type'];
      if (contentType == null || !contentType.contains('application/json')) {
        throw Exception('Unexpected content type: $contentType');
      }

      final jsonResponse = json.decode(response.body);

      if (response.statusCode == 200) {
        final responseData = jsonResponse['data'] as Map<String, dynamic>;
        return NFTsResponse.fromJson(responseData);
      } else {
        throw Exception(jsonResponse['message'] ?? 'Failed to load NFTs');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ================================
  // ORDERS
  // ================================

  Future<OrdersResponse> fetchOrdersList() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/orders'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return OrdersResponse.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load orders list');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<OrderDetailResponse> fetchOrderDetail(int orderId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders/detail/$orderId'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return OrderDetailResponse.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load order details');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ================================
  // MERCHANDISE
  // ================================

  Future<ApparelResponse> fetchApparelList() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/merchandise/list/apparel'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return ApparelResponse.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load apparel list');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<ApparelProductDetail> fetchApparelDetail(int productId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/merchandise/detail/$productId'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return ApparelProductDetail.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load product details');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<VinylResponse> fetchVinylList() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/merchandise/list/vinyl'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return VinylResponse.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load vinyl list');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<VinylProductDetail> fetchVinylDetail(int productId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/merchandise/detail/$productId'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return VinylProductDetail.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load vinyl details');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<PromotionalResponse> fetchPromotionalList() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/merchandise/list/promotional-1'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return PromotionalResponse.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load promotional items list');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<PromotionalProductDetail> fetchPromotionalDetail(int productId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/merchandise/detail/$productId'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return PromotionalProductDetail.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load promotional item details');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ================================
  // BEAT STORE
  // ================================

  Future<BeatStoreResponse> fetchBeatStoreList({int? categoryId}) async {
    try {
      final Uri uri = Uri.parse('$baseUrl/beat_store/list');
      final Map<String, dynamic> body = {};

      if (categoryId != null) {
        body['category'] = categoryId;
      }

      final response = await http.post(
        uri,
        headers: await getHeaders(),
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['data'] == null) {
          throw Exception('No data in response. Available keys: ${jsonResponse.keys}');
        }

        return BeatStoreResponse.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load beat store list. Status: ${response.statusCode}. Body: ${response.body}');
      }
    } catch (e) {
      if (e is http.ClientException) {
        throw Exception('Network error: ${e.message}');
      }
      rethrow;
    }
  }

  Future<List<BeatStoreCategory>> fetchBeatStoreCategories() async {
    try {
      final url = Uri.parse('$baseUrl/beat_store/categories');

      final response = await http.get(
        url,
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['data'] != null && jsonResponse['data']['categories'] != null) {
          return (jsonResponse['data']['categories'] as List)
              .map((category) => BeatStoreCategory.fromJson(category))
              .toList();
        } else if (jsonResponse['categories'] != null) {
          return (jsonResponse['categories'] as List)
              .map((category) => BeatStoreCategory.fromJson(category))
              .toList();
        } else if (jsonResponse['data'] != null && jsonResponse['data'] is List) {
          return (jsonResponse['data'] as List)
              .map((category) => BeatStoreCategory.fromJson(category))
              .toList();
        } else {
          throw Exception('Unexpected categories response structure. Available keys: ${jsonResponse.keys}');
        }
      } else {
        throw Exception('Failed to load categories. Status: ${response.statusCode}');
      }
    } catch (e) {
      if (e is http.ClientException) {
        throw Exception('Network error: ${e.message}');
      }
      rethrow;
    }
  }

  Future<BeatStoreProductDetail> fetchBeatStoreDetail(int productId) async {
    try {
      final url = Uri.parse('$baseUrl/beat_store/detail/$productId');

      final response = await http.get(
        url,
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['data'] == null) {
          throw Exception('No data in response. Available keys: ${jsonResponse.keys}');
        }
        return BeatStoreProductDetail.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load product detail. Status: ${response.statusCode}');
      }
    } catch (e) {
      if (e is http.ClientException) {
        throw Exception('Network error: ${e.message}');
      }
      rethrow;
    }
  }

  // ================================
  // SUBSCRIPTIONS & PACKAGES
  // ================================

  Future<PackageResponse> fetchPackageList() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/packages'),
        headers: await getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return PackageResponse.fromJson(jsonResponse);
      } else {
        throw Exception('Failed to load packages. Status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to load packages: $e');
    }
  }

  Future<Map<String, dynamic>> flutterSubscribe({
    required int packageId,
    required String orderId,
    String? discountCode,
  }) async {
    try {
      final headers = await getHeaders();

      final requestBody = {
        'package_id': packageId,
        'type': 'paypal',
        'data': {
          'orderID': orderId,
        },
        if (discountCode != null && discountCode.isNotEmpty) 'discount_code': discountCode,
      };

      developer.log('=== FLUTTER SUBSCRIBE REQUEST ===');
      developer.log('Endpoint: $baseUrl/packages/account/flutter-subscribe');
      developer.log('Request body: $requestBody');

      final response = await http.post(
        Uri.parse('$baseUrl/packages/account/flutter-subscribe'),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      final responseBody = jsonDecode(response.body);
      developer.log('=== FLUTTER SUBSCRIBE RESPONSE ===');
      developer.log('Status code: ${response.statusCode}');
      developer.log('Response: $responseBody');

      if (response.statusCode == 200) {
        return responseBody;
      } else {
        throw Exception(responseBody['message'] ?? 'Failed to process subscription');
      }
    } catch (e) {
      developer.log('=== FLUTTER SUBSCRIBE ERROR ===');
      developer.log('Error: $e');
      rethrow;
    }
  }
// ================================
// PAYMENT & PURCHASE - FIXED VERSION
// ================================

  Future<Map<String, dynamic>> createPayPalOrder({
    required List<Map<String, dynamic>> products,
    required Map<String, dynamic> shippingAddress,
    required String returnUrl,
    required String cancelUrl,
  }) async {
    try {
      final headers = await getHeaders();

      final requestBody = {
        'products': products,
        'shipping_address': shippingAddress,
        'return_url': returnUrl,
        'cancel_url': cancelUrl,
      };

      debugPrint('Creating PayPal order with data: $requestBody');

      final response = await http.post(
        Uri.parse('$baseUrl/paypal/create-order'),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      final responseBody = jsonDecode(response.body);
      debugPrint('PayPal order creation response: $responseBody');

      if (response.statusCode == 200) {
        return responseBody;
      } else {
        throw Exception(responseBody['message'] ?? 'Failed to create PayPal order');
      }
    } catch (e) {
      debugPrint('Error creating PayPal order: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> capturePayPalPayment(String orderId) async {
    try {
      final headers = await getHeaders();

      debugPrint('=== CAPTURING PAYPAL PAYMENT ===');
      debugPrint('Order ID: $orderId');

      // FIXED: This should be POST to /capture-payment
      final response = await http.post(
        Uri.parse('$baseUrl/paypal/capture-payment'),
        headers: headers,
        body: jsonEncode({
          'order_id': orderId,
        }),
      );

      final responseBody = jsonDecode(response.body);
      debugPrint('PayPal capture response: $responseBody');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return responseBody;
      } else {
        throw Exception(responseBody['message'] ?? 'Failed to capture PayPal payment');
      }
    } catch (e) {
      debugPrint('Error capturing PayPal payment: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> verifyPayPalPayment(String orderId) async {
    try {
      final headers = await getHeaders();

      debugPrint('Verifying PayPal payment: $orderId');

      // This should be POST based on your route
      final response = await http.post(
        Uri.parse('$baseUrl/paypal/verify-payment/$orderId'),
        headers: headers,
      );

      final responseBody = jsonDecode(response.body);
      debugPrint('PayPal verify response: $responseBody');

      return responseBody;
    } catch (e) {
      debugPrint('Error verifying PayPal payment: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> checkPaymentStatus(String orderId) async {
    try {
      final headers = await getHeaders();

      debugPrint('Checking payment status for: $orderId');

      // This is GET - correct
      final response = await http.get(
        Uri.parse('$baseUrl/paypal/check-status/$orderId'),
        headers: headers,
      );

      final responseBody = jsonDecode(response.body);
      debugPrint('Payment status response: $responseBody');

      if (response.statusCode == 200) {
        return responseBody;
      } else {
        throw Exception(responseBody['message'] ?? 'Failed to check payment status');
      }
    } catch (e) {
      debugPrint('Error checking payment status: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> recordPurchase({
    required String paymentMethod,
    required String orderId,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    required Map<String, dynamic> shippingDetails,
    String? discountCode,
    int? points,
    required String paymentId,
  }) async {
    try {
      final headers = await getHeaders();

      // Determine endpoint based on product types
      final bool hasMerchandise = items.any((item) =>
      item['product_type'] != 'beat' && item['product_type'] != 'package');
      final bool hasBeatStore = items.any((item) =>
      item['product_type'] == 'beat');

      String endpoint;
      if (hasMerchandise) {
        endpoint = '$baseUrl/merchandise/flutter-purchase';
      } else if (hasBeatStore) {
        endpoint = '$baseUrl/beat-store/flutter-purchase';
      } else {
        throw Exception('No valid product types found');
      }

      final List<Map<String, dynamic>> formattedProducts = [];

      for (final item in items) {
        if (item['product_type'] == 'beat') {
          // Beat store items
          formattedProducts.add({
            'productDetail': {
              'id': item['beat_store_id'],
              'name': item['name'],
              'price': item['price'],
            },
            'quantity': item['quantity'],
            'totalPrice': item['total_price'],
            'productType': 'beat',
            'licenceId': item['licence_id'],
          });
        } else {
          // Merchandise items
          formattedProducts.add({
            'productDetail': {
              'id': item['product_id'],
              'name': item['name'],
              'price': item['price'],
            },
            'quantity': item['quantity'],
            'totalPrice': item['total_price'],
            'productType': item['product_type'] ?? 'merchandise',
            'size': item['size'],
            'color': item['color'],
          });
        }
      }

      final requestBody = {
        'type': paymentMethod,
        'products': jsonEncode(formattedProducts),
        'shipping_address': jsonEncode(shippingDetails),
        'data': {
          'orderID': orderId,
        },
        if (discountCode != null) 'discount_code': discountCode,
        if (points != null) 'points': points,
      };

      debugPrint('Recording purchase to: $endpoint');
      debugPrint('Purchase data: $requestBody');

      final response = await http.post(
        Uri.parse(endpoint),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      final responseBody = jsonDecode(response.body);
      debugPrint('Purchase recording response: $responseBody');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return responseBody;
      } else {
        throw Exception(responseBody['message'] ?? 'Failed to record purchase');
      }
    } catch (e) {
      debugPrint('Error recording purchase: $e');
      rethrow;
    }
  }
  // ===============================
  // DOWNLOADS
  // ===============================

  Future<Map<String, dynamic>> addToDownloadSongs(int musicId) async {
    try {
      final headers = await getHeaders();

      final response = await http.post(
        Uri.parse('$baseUrl/music/download/add/$musicId'),
        headers: headers,
      );

      // Check if response is valid JSON
      if (response.body.trim().isEmpty) {
        return {'code': 500, 'message': 'Empty response from server'};
      }

      // Check if response is HTML (error)
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>')) {
        return {
          'code': response.statusCode,
          'message': 'Server error'
        };
      }

      final responseBody = jsonDecode(response.body);
      return responseBody;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getDownloadedSongs() async {
    try {
      final headers = await getHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/music/download/'),
        headers: headers,
      );

      // Check if response is valid JSON
      if (response.body.trim().isEmpty) {
        return {'code': 500, 'message': 'Empty response from server'};
      }

      // Check if response is HTML (error)
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>')) {
        return {
          'code': response.statusCode,
          'message': 'Authentication required',
          'error': 'HTML_RESPONSE'
        };
      }

      // Try to parse JSON
      try {
        final responseBody = jsonDecode(response.body);
        return responseBody;
      } catch (jsonError) {
        return {
          'code': 500,
          'message': 'Invalid JSON response',
          'error': 'JSON_PARSE_ERROR'
        };
      }
    } catch (e) {
      rethrow;
    }
  }

  // New method: Get downloaded songs as List<Song>
  Future<List<Song>> getDownloadedSongsList() async {
    try {
      final response = await getDownloadedSongs();

      // Check if API call was successful
      if (response['code'] == 200) {
        // Check if data structure is valid
        if (response['data'] != null &&
            response['data']['music_download'] != null &&
            response['data']['music_download']['data'] != null) {

          final musicData = response['data']['music_download']['data'] as List;
          final List<Song> songs = [];

          for (var music in musicData) {
            try {
              // Parse the dataAudio JSON string if it exists
              Map<String, dynamic> dataAudio = {};
              if (music['dataAudio'] != null && music['dataAudio'] is String) {
                try {
                  dataAudio = jsonDecode(music['dataAudio']);
                } catch (e) {
                  // Silent error handling
                }
              }

              // Fix image URL
              String imageUrl = music['image']?.toString() ?? '';
              if (imageUrl.isNotEmpty) {
                imageUrl = imageUrl.replaceAll('/public/storage/', '/storage/');
                if (imageUrl.startsWith('/')) {
                  imageUrl = 'https://spy-damusic.com$imageUrl';
                }
              }

              final song = Song(
                id: music['music_id']?.toString() ?? '',
                title: music['name']?.toString() ?? 'Unknown Track',
                artist: music['artist_name']?.toString() ?? 'Unknown Artist',
                album: dataAudio['album']?.toString() ?? '',
                image: imageUrl,
                audioUrl: music['audio_file']?.toString() ?? '',
                price: (music['price'] as num?)?.toDouble() ?? 0.0,
                plays: 0,
                isExplicit: false,
                isInstrumental: false,
                isNewRelease: false,
                producers: [],
              );

              songs.add(song);
            } catch (e) {
              print('Error parsing song: $e');
            }
          }

          return songs;
        } else {
          throw Exception('Invalid data structure in API response');
        }
      } else {
        throw Exception('API Error: ${response['message']}');
      }
    } catch (e) {
      rethrow;
    }
  }

  // Method to check if user is authenticated
  Future<bool> checkAuthentication() async {
    try {
      final headers = await getHeaders();

      // Make a simple test request to check authentication
      final response = await http.get(
        Uri.parse('$baseUrl/music/download/'),
        headers: headers,
      );

      return response.statusCode == 200 && !response.body.trim().startsWith('<!DOCTYPE html>');
    } catch (e) {
      return false;
    }
  }

  // Method to download image file
  Future<String?> downloadImage(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        // This method would be used by DownloadService to get image bytes
        // The actual file writing should happen in DownloadService
        return imageUrl; // Return URL for reference, actual download happens in DownloadService
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ================================
  // UTILITIES
  // ================================

  Future<SearchResponse> search(String query) async {
    try {
      final headers = await getHeaders();
      final body = {'query': query};

      final response = await http.post(
        Uri.parse('$baseUrl/search'),
        headers: headers,
        body: json.encode(body),
      );

      if (response.statusCode != 200) {
        final jsonResponse = json.decode(response.body);
        final errorMessage = jsonResponse['message'] ?? 'Failed to perform search';
        throw Exception(errorMessage);
      }

      final jsonResponse = json.decode(response.body);
      return SearchResponse.fromJson(jsonResponse['data'] ?? {});
    } catch (e) {
      throw Exception('Search failed: ${e.toString()}');
    }
  }

  Future<void> trackShare({
    required String shareId,
    String? specificPlatform,
  }) async {
    try {
      final headers = await getHeaders();
      headers.remove('Content-Type');

      final body = {
        'platform': specificPlatform ?? 'app',
        'share_id': shareId,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/track-share'),
        headers: headers,
        body: body,
      );

      if (response.statusCode != 200) {
        final jsonResponse = json.decode(response.body);
        final errorMessage = jsonResponse['message'] ?? 'Failed to track share';
        throw Exception(errorMessage);
      }
    } catch (e) {
      throw Exception('Share tracking failed: ${e.toString()}');
    }
  }

  Future<void> logError({
    required String error,
    required String stackTrace,
    required String context,
  }) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/log-error'),
        headers: await getHeaders(),
        body: json.encode({
          'error': error,
          'stack_trace': stackTrace,
          'context': context,
        }),
      );
    } catch (e) {
      throw Exception('Failed to log error');
    }
  }

  Future<bool> verifyAudioUrl(String url) async {
    try {
      final response = await http.head(
        Uri.parse(url),
        headers: await getHeaders(forAudio: true),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ================================
  // PRIVATE HELPER METHODS
  // ================================

  List<dynamic> _parseMusicResponse(http.Response response) {
    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);

      if (jsonResponse is Map<String, dynamic> && jsonResponse['data'] != null) {
        final data = jsonResponse['data'];

        if (data['artists'] != null) {
          return data['artists'] is List ? data['artists'] : [data['artists']];
        }
        else if (data['categories'] != null) {
          return data['categories'] is List ? data['categories'] : [data['categories']];
        }
        else if (data['albums'] != null) {
          return data['albums'] is List ? data['albums'] : [data['albums']];
        }
        else if (data['labels'] != null) {
          return data['labels'] is List ? data['labels'] : [data['labels']];
        }
      }
      return [];
    } else {
      throw Exception('Failed to load data: ${response.statusCode} - ${response.body}');
    }
  }

  String _parseErrorMessage(http.Response response) {
    try {
      final errorResponse = jsonDecode(response.body);
      return errorResponse['message'] ??
          errorResponse['error'] ??
          'Request failed (${response.statusCode})';
    } catch (_) {
      return 'Request failed (${response.statusCode})';
    }
  }

  void _stopMusicPlayback() {

  }
}