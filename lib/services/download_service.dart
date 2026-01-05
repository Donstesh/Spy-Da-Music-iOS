import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/services/auth_service.dart';

class DownloadService {
  static final DownloadService _instance = DownloadService._internal();
  factory DownloadService() => _instance;
  DownloadService._internal();

  static const String _hiddenFolderName = '.spyda_music_downloads';
  static Directory? _downloadsDirectory;

  final ApiService _apiService = ApiService();

  // Initialize downloads directory
  Future<void> _initDownloadsDirectory() async {
    if (_downloadsDirectory != null) return;

    final appDir = await getApplicationDocumentsDirectory();
    _downloadsDirectory = Directory('${appDir.path}/$_hiddenFolderName');

    if (!await _downloadsDirectory!.exists()) {
      await _downloadsDirectory!.create(recursive: true);
      final noMediaFile = File('${_downloadsDirectory!.path}/.nomedia');
      await noMediaFile.writeAsString('');
    }
  }

  // Check if song is downloaded
  Future<bool> isSongDownloaded(Song song) async {
    await _initDownloadsDirectory();
    final filePath = '${_downloadsDirectory!.path}/${_getFileName(song)}';
    return File(filePath).existsSync();
  }

  // Get download file path
  Future<String?> getDownloadPath(Song song) async {
    await _initDownloadsDirectory();
    final filePath = '${_downloadsDirectory!.path}/${_getFileName(song)}';
    return File(filePath).existsSync() ? filePath : null;
  }

  // Get all downloaded songs
  Future<List<Song>> getDownloadedSongs() async {
    await _initDownloadsDirectory();
    final List<Song> downloadedSongs = [];

    try {
      final files = _downloadsDirectory!.listSync();

      for (final file in files) {
        if (file is File && !file.path.endsWith('.nomedia') && file.path.endsWith('.json')) {
          final song = await _readSongMetadata(file.path);
          if (song != null) {
            downloadedSongs.add(song);
          }
        }
      }
    } catch (e) {
      // Silent error handling
    }

    return downloadedSongs;
  }

  // REAL DOWNLOAD WITH PROPER HEADERS
  Future<DownloadResult> downloadSong(Song song) async {
    try {
      // Check if already downloaded
      if (await isSongDownloaded(song)) {
        return DownloadResult(
          success: true,
          message: 'Song already downloaded',
          filePath: await getDownloadPath(song),
        );
      }

      await _initDownloadsDirectory();

      final fileName = _getFileName(song);
      final filePath = '${_downloadsDirectory!.path}/$fileName';
      final metadataPath = '${_downloadsDirectory!.path}/${_getMetadataFileName(song)}';
      final file = File(filePath);

      // Get the actual audio URL from your API
      final audioUrl = song.audioUrl;
      if (audioUrl.isEmpty) {
        return DownloadResult(success: false, message: 'No audio URL available');
      }

      // Get proper authentication headers
      final headers = await AuthService.getAudioHeaders();

      // Create HTTP request with proper headers
      final client = http.Client();
      final response = await client.get(
        Uri.parse(audioUrl),
        headers: headers,
      );

      if (response.statusCode == 200) {
        // Check if we actually got audio data
        if (response.bodyBytes.isEmpty) {
          return DownloadResult(
            success: false,
            message: 'Downloaded file is empty',
          );
        }

        // Write the actual file bytes
        await file.writeAsBytes(response.bodyBytes);

        // Verify the file was written
        final savedFile = File(filePath);
        final fileSize = await savedFile.length();

        if (fileSize == 0) {
          await savedFile.delete();
          return DownloadResult(
            success: false,
            message: 'File save failed',
          );
        }

        // Save metadata
        await _saveSongMetadata(song, metadataPath, filePath);

        // Record download in your backend
        await _recordSongDownload(song);

        return DownloadResult(
          success: true,
          message: 'Download completed',
          filePath: filePath,
        );
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        return DownloadResult(
          success: false,
          message: 'Download failed: Authentication required',
        );
      } else {
        return DownloadResult(
          success: false,
          message: 'Download failed: HTTP ${response.statusCode}',
        );
      }
    } catch (e) {
      return DownloadResult(
        success: false,
        message: 'Download error',
      );
    }
  }

  // Record download in backend
  Future<void> _recordSongDownload(Song song) async {
    try {
      await _apiService.addToDownloadSongs(int.parse(song.id));
    } catch (e) {
      // Silent error handling
    }
  }

  // Save song metadata
  Future<void> _saveSongMetadata(Song song, String metadataPath, String filePath) async {
    try {
      final metadata = {
        'id': song.id,
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'image': song.image,
        'localFilePath': filePath,
        'originalAudioUrl': song.audioUrl,
        'price': song.price,
        'downloadDate': DateTime.now().toIso8601String(),
      };

      final metadataFile = File(metadataPath);
      await metadataFile.writeAsString(jsonEncode(metadata));
    } catch (e) {
      // Silent error handling
    }
  }

  // Read song metadata
  Future<Song?> _readSongMetadata(String metadataPath) async {
    try {
      final metadataFile = File(metadataPath);
      if (await metadataFile.exists()) {
        final metadataJson = await metadataFile.readAsString();
        final metadata = jsonDecode(metadataJson);

        return Song(
          id: metadata['id'] ?? '',
          title: metadata['title'] ?? 'Unknown',
          artist: metadata['artist'] ?? 'Unknown',
          album: metadata['album'],
          image: metadata['image'] ?? '',
          audioUrl: metadata['localFilePath'] ?? '',
          price: (metadata['price'] as num?)?.toDouble() ?? 0.0,
          plays: 0,
          isExplicit: false,
          isInstrumental: false,
          isNewRelease: false,
          producers: [],
        );
      }
    } catch (e) {
      // Silent error handling
    }
    return null;
  }

  // Delete downloaded song
  Future<bool> deleteDownloadedSong(Song song) async {
    try {
      await _initDownloadsDirectory();
      final filePath = '${_downloadsDirectory!.path}/${_getFileName(song)}';
      final metadataPath = '${_downloadsDirectory!.path}/${_getMetadataFileName(song)}';

      final file = File(filePath);
      final metadataFile = File(metadataPath);

      bool deleted = false;

      if (await file.exists()) {
        await file.delete();
        deleted = true;
      }

      if (await metadataFile.exists()) {
        await metadataFile.delete();
      }

      return deleted;
    } catch (e) {
      return false;
    }
  }

  // Get storage info
  Future<StorageInfo> getStorageInfo() async {
    await _initDownloadsDirectory();

    int totalSize = 0;
    int fileCount = 0;

    try {
      final files = _downloadsDirectory!.listSync();

      for (final file in files) {
        if (file is File && !file.path.endsWith('.nomedia') && file.path.endsWith('.mp3')) {
          final stat = await file.stat();
          totalSize += stat.size;
          fileCount++;
        }
      }
    } catch (e) {
      // Silent error handling
    }

    return StorageInfo(
      totalSize: totalSize,
      fileCount: fileCount,
    );
  }

  // Helper methods
  String _getFileName(Song song) {
    final safeTitle = song.title.replaceAll(RegExp(r'[^\w\s-]'), '_');
    final safeArtist = song.artist.replaceAll(RegExp(r'[^\w\s-]'), '_');
    return '${song.id}_${safeTitle}_$safeArtist.mp3';
  }

  String _getMetadataFileName(Song song) {
    final safeTitle = song.title.replaceAll(RegExp(r'[^\w\s-]'), '_');
    final safeArtist = song.artist.replaceAll(RegExp(r'[^\w\s-]'), '_');
    return '${song.id}_${safeTitle}_$safeArtist.json';
  }
}

class DownloadResult {
  final bool success;
  final String message;
  final String? filePath;

  DownloadResult({
    required this.success,
    required this.message,
    this.filePath,
  });
}

class StorageInfo {
  final int totalSize;
  final int fileCount;

  StorageInfo({
    required this.totalSize,
    required this.fileCount,
  });

  String get formattedSize {
    if (totalSize < 1024) return '$totalSize B';
    if (totalSize < 1048576) return '${(totalSize / 1024).toStringAsFixed(1)} KB';
    return '${(totalSize / 1048576).toStringAsFixed(1)} MB';
  }
}