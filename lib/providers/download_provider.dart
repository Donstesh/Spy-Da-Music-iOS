import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/services/download_service.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/widgets/player/player_controller.dart';

class DownloadProvider with ChangeNotifier {
  final DownloadService _downloadService = DownloadService();
  final ApiService _apiService = ApiService();

  final Map<String, bool> _downloadProgress = {};
  final Map<String, String> _downloadErrors = {};
  final List<Song> _downloadedSongs = [];
  final List<Song> _apiDownloadSongs = [];

  bool _isLoading = false;
  bool _isLoadingApiSongs = false;
  bool _apiError = false;
  String? _apiErrorMessage;
  StorageInfo? _storageInfo;
  bool _showApiSongs = false;
  bool _hasInternetConnection = true;

  // Getters
  bool get isLoading => _isLoading;
  bool get isLoadingApiSongs => _isLoadingApiSongs;
  bool get apiError => _apiError;
  String? get apiErrorMessage => _apiErrorMessage;
  List<Song> get downloadedSongs => _downloadedSongs;
  List<Song> get apiDownloadSongs => _apiDownloadSongs;
  StorageInfo? get storageInfo => _storageInfo;
  bool get showApiSongs => _showApiSongs;
  bool get hasInternetConnection => _hasInternetConnection;
  bool isDownloading(String songId) => _downloadProgress[songId] ?? false;
  String? getDownloadError(String songId) => _downloadErrors[songId];

  bool get shouldShowApiSongs {
    return _showApiSongs && _hasInternetConnection && _apiDownloadSongs.isNotEmpty;
  }

  void setInternetConnection(bool connected) {
    _hasInternetConnection = connected;
    if (connected) {
      _downloadMissingImagesForDownloadedSongs();
    }
    notifyListeners();
  }

  void toggleShowApiSongs() {
    if (!_hasInternetConnection) return;
    _showApiSongs = !_showApiSongs;
    notifyListeners();
  }

  void resetView() {
    _showApiSongs = false;
    notifyListeners();
  }

  Future<bool> checkIfDownloaded(Song song) async {
    return await _downloadService.isSongDownloaded(song);
  }

  Future<String?> getDownloadPath(Song song) async {
    return await _downloadService.getDownloadPath(song);
  }

  Future<String?> _downloadSongImage(Song song) async {
    try {
      if (song.image.isEmpty) return null;

      final directory = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${directory.path}/downloaded_images');
      if (!await imagesDir.exists()) {
        await imagesDir.create(recursive: true);
      }

      final imageName = '${song.id}_cover.jpg';
      final imageFile = File('${imagesDir.path}/$imageName');

      final response = await http.get(Uri.parse(song.image));
      if (response.statusCode == 200) {
        await imageFile.writeAsBytes(response.bodyBytes);
        return imageFile.path;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<String?> _getLocalImagePath(Song song) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${directory.path}/downloaded_images');
      if (!await imagesDir.exists()) return null;

      final imageFile = File('${imagesDir.path}/${song.id}_cover.jpg');
      if (await imageFile.exists()) {
        return imageFile.path;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _downloadMissingImagesForDownloadedSongs() async {
    if (!_hasInternetConnection) return;

    for (final song in _downloadedSongs) {
      if (!song.hasLocalImage && song.image.isNotEmpty) {
        final String? localImagePath = await _downloadSongImage(song);
        if (localImagePath != null) {
          final index = _downloadedSongs.indexWhere((s) => s.id == song.id);
          if (index != -1) {
            _downloadedSongs[index] = song.copyWith(localImagePath: localImagePath);
          }
        }
      }
    }
    notifyListeners();
  }

  Future<void> _fetchApiDownloadSongs() async {
    if (!_hasInternetConnection) {
      _apiError = true;
      _apiErrorMessage = 'No internet connection';
      notifyListeners();
      return;
    }

    _isLoadingApiSongs = true;
    _apiError = false;
    _apiErrorMessage = null;
    notifyListeners();

    try {
      final isAuthenticated = await _apiService.checkAuthentication();
      if (!isAuthenticated) {
        _apiError = true;
        _apiErrorMessage = 'Authentication failed';
        return;
      }

      final songs = await _apiService.getDownloadedSongsList();
      _apiDownloadSongs.clear();
      _apiDownloadSongs.addAll(songs);
    } catch (e) {
      _apiError = true;
      _apiErrorMessage = 'Failed to load your downloads';
    } finally {
      _isLoadingApiSongs = false;
      notifyListeners();
    }
  }

  List<Song> getDisplaySongs() {
    if (shouldShowApiSongs) {
      return _apiDownloadSongs;
    } else {
      return _downloadedSongs;
    }
  }

  Future<void> downloadSong({
    required Song song,
    required BuildContext context,
    bool isRedownload = false,
  }) async {
    if (_downloadProgress[song.id] == true) return;

    _downloadProgress[song.id] = true;
    _downloadErrors.remove(song.id);
    notifyListeners();

    try {
      final audioResult = await _downloadService.downloadSong(song);

      if (audioResult.success) {
        String? localImagePath;
        if (_hasInternetConnection && song.image.isNotEmpty) {
          localImagePath = await _downloadSongImage(song);
        }

        final Song downloadedSong = song.copyWith(
          localAudioPath: audioResult.filePath,
          localImagePath: localImagePath,
        );

        if (!isRedownload && _hasInternetConnection) {
          try {
            final musicId = int.tryParse(song.id);
            if (musicId != null) {
              await _apiService.addToDownloadSongs(musicId);
            }
          } catch (e) {
            // Silent error
          }
        }

        _downloadedSongs.removeWhere((s) => s.id == song.id);
        _downloadedSongs.add(downloadedSong);

        if (shouldShowApiSongs) {
          _showApiSongs = false;
        }
      } else {
        _downloadErrors[song.id] = audioResult.message;
      }
    } catch (e) {
      _downloadErrors[song.id] = e.toString();
    } finally {
      _downloadProgress.remove(song.id);
      notifyListeners();
    }
  }

  Future<void> redownloadSong({
    required Song song,
    required BuildContext context,
  }) async {
    await downloadSong(
      song: song,
      context: context,
      isRedownload: true,
    );
  }

  Future<void> playDownloadedSong(Song song, BuildContext context) async {
    try {
      final playerController = Provider.of<PlayerController>(context, listen: false);
      final isDownloaded = await checkIfDownloaded(song);
      if (!isDownloaded) return;

      final filePath = await getDownloadPath(song);
      if (filePath == null) {
        throw Exception('Local file path not found');
      }

      await playerController.playDownloadedSong(song);
    } catch (e) {
      // Silent error
    }
  }

  Future<void> _loadDownloadedSongs() async {
    _isLoading = true;
    notifyListeners();

    try {
      _downloadedSongs.clear();
      final songs = await _downloadService.getDownloadedSongs();

      for (final song in songs) {
        final String? localImagePath = await _getLocalImagePath(song);
        final enhancedSong = song.copyWith(localImagePath: localImagePath);
        _downloadedSongs.add(enhancedSong);
      }

      _storageInfo = await _downloadService.getStorageInfo();
    } catch (e) {
      // Silent error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteDownloadedSong(Song song) async {
    try {
      final audioSuccess = await _downloadService.deleteDownloadedSong(song);

      if (song.localImagePath != null && song.localImagePath!.isNotEmpty) {
        try {
          final imageFile = File(song.localImagePath!);
          if (await imageFile.exists()) {
            await imageFile.delete();
          }
        } catch (e) {
          // Silent error
        }
      }

      if (audioSuccess) {
        _downloadedSongs.removeWhere((s) => s.id == song.id);
        notifyListeners();
      }
    } catch (e) {
      // Silent error
    }
  }

  Future<void> initialize() async {
    if (_hasInternetConnection) {
      await _fetchApiDownloadSongs();
    }
    await _loadDownloadedSongs();

    if (_hasInternetConnection) {
      _downloadMissingImagesForDownloadedSongs();
    }
  }

  Future<void> refresh() async {
    await initialize();
  }

  void clearError(String songId) {
    _downloadErrors.remove(songId);
    notifyListeners();
  }

  void clearApiError() {
    _apiError = false;
    _apiErrorMessage = null;
    notifyListeners();
  }
}