import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/providers/download_provider.dart';
import 'package:spyda_music/core/widgets/player/player_controller.dart';
import 'package:spyda_music/core/widgets/player/mini_player.dart';
import 'package:spyda_music/core/widgets/player/full_screen_player.dart';
import 'package:spyda_music/services/connectivity_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({Key? key}) : super(key: key);

  @override
  _DownloadsScreenState createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> with SingleTickerProviderStateMixin {
  bool _isRefreshing = false;
  bool _isGridView = true;
  late AnimationController _animationController;
  bool _hasInternetConnection = true;
  bool _showNoInternetSnackbar = false;
  bool _isInitialLoading = true;

  final Map<String, bool> _imageCache = {};
  final Map<String, bool> _audioFileCache = {};
  final Map<String, String> _songIdToAudioPath = {};

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });

    ConnectivityService.connectivityStream.listen((results) {
      _updateConnectionStatus(results);
    });
  }

  Future<void> _initializeData() async {
    try {
      await Provider.of<DownloadProvider>(context, listen: false).initialize();
      await _preCacheDownloadedFiles();
    } catch (e) {
    } finally {
      if (mounted) {
        setState(() {
          _isInitialLoading = false;
        });
      }
    }
  }

  Future<void> _preCacheDownloadedFiles() async {
    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
    final downloadedSongs = downloadProvider.downloadedSongs;
    _audioFileCache.clear();
    _songIdToAudioPath.clear();

    for (final song in downloadedSongs) {
      final imagePath = song.effectiveImagePath;
      final isLocalImage = song.hasLocalImage;

      if (isLocalImage && imagePath.isNotEmpty) {
        final file = File(imagePath);
        _imageCache[imagePath] = await file.exists();
      }

      await _cacheAudioFileForSong(song);
    }
  }

  Future<void> _cacheAudioFileForSong(Song song) async {
    bool fileFound = false;
    String? foundPath;

    if (song.localAudioPath != null && song.localAudioPath!.isNotEmpty) {
      final file = File(song.localAudioPath!);
      if (await file.exists()) {
        _audioFileCache[song.localAudioPath!] = true;
        _songIdToAudioPath[song.id] = song.localAudioPath!;
        fileFound = true;
        foundPath = song.localAudioPath!;
      } else {
      }
    }

    if (!fileFound) {
      try {
        final List<Directory?> searchDirs = await _getSearchDirectories();

        for (final dir in searchDirs) {
          if (dir != null && await dir.exists()) {
            final possiblePath = await _findSongFileInDirectory(dir, song);
            if (possiblePath != null) {
              _audioFileCache[possiblePath] = true;
              _songIdToAudioPath[song.id] = possiblePath;
              fileFound = true;
              foundPath = possiblePath;
              break;
            }
          }
        }
      } catch (e) {
      }
    }

    if (!fileFound) {
      if (song.localAudioPath != null) {
        _audioFileCache[song.localAudioPath!] = false;
      }
    } else {
    }
  }

  Future<List<Directory?>> _getSearchDirectories() async {
    final List<Directory?> dirs = [];

    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      dirs.add(appDocDir);

      final appCacheDir = await getTemporaryDirectory();
      dirs.add(appCacheDir);

      dirs.add(Directory('/storage/emulated/0/Download'));
      dirs.add(Directory('/storage/emulated/0/Music'));
      dirs.add(Directory('/storage/emulated/0/Android/data/com.spydamusic.spyda_music/files/Music'));
    } catch (e) {
    }

    return dirs;
  }

  Future<String?> _findSongFileInDirectory(Directory dir, Song song) async {
    try {
      final List<FileSystemEntity> entities = await dir.list().toList();

      final cleanSongTitle = _cleanString(song.title);

      for (final entity in entities) {
        if (entity is File) {
          final filePath = entity.path;

          if (_isAudioFile(filePath)) {
            final fileName = _cleanString(path.basename(filePath));

            if (fileName.contains(song.id) || fileName.contains(cleanSongTitle)) {
              return filePath;
            }
          }
        } else if (entity is Directory) {
          final foundPath = await _findSongFileInDirectory(entity, song);
          if (foundPath != null) {
            return foundPath;
          }
        }
      }
    } catch (e) {
    }
    return null;
  }

  String _cleanString(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(' ', '')
        .trim();
  }

  bool _isAudioFile(String filePath) {
    final ext = filePath.toLowerCase().split('.').last;
    return ['mp3', 'm4a', 'aac', 'wav', 'ogg', 'flac'].contains(ext);
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final isConnected = results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.ethernet) ||
        results.contains(ConnectivityResult.vpn);

    if (mounted) {
      setState(() {
        _hasInternetConnection = isConnected;
      });

      final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
      downloadProvider.setInternetConnection(isConnected);

      if (!isConnected && !_showNoInternetSnackbar) {
        _showNoInternetSnackbar = true;
        _showTemporaryNoInternetSnackbar();
      } else if (isConnected && _showNoInternetSnackbar) {
        _showNoInternetSnackbar = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Internet connection restored'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _showTemporaryNoInternetSnackbar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.white, size: 20.w),
            SizedBox(width: 8.w),
            Text('No internet connection'),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(16.w),
      ),
    );
  }

  Future<void> _checkInternetConnection() async {
    try {
      final isConnected = await ConnectivityService.isConnected();
      if (mounted) {
        setState(() {
          _hasInternetConnection = isConnected;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasInternetConnection = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _imageCache.clear();
    _audioFileCache.clear();
    _songIdToAudioPath.clear();
    super.dispose();
  }

  Future<void> _refreshDownloads() async {
    if (!mounted) return;

    setState(() {
      _isRefreshing = true;
    });

    try {
      await Provider.of<DownloadProvider>(context, listen: false).refresh();
      await _preCacheDownloadedFiles();
    } catch (e) {
      if (!_hasInternetConnection) {
        _showTemporaryNoInternetSnackbar();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  void _toggleAvailableSongs() {
    if (!_hasInternetConnection) {
      _showTemporaryNoInternetSnackbar();
      return;
    }

    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
    downloadProvider.toggleShowApiSongs();
  }

  void _navigateToDashboard() {
    _checkInternetConnection().then((_) {
      if (!_hasInternetConnection) {
        _showNoInternetDialog();
        return;
      }

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/dashboard',
            (route) => false,
      );
    });
  }

  void _showNoInternetDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.orange),
            SizedBox(width: 8.w),
            Text(
              'No Internet Connection',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18.sp),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please connect to the internet to access the dashboard.',
              style: TextStyle(color: Colors.white70, fontSize: 14.sp),
            ),
            SizedBox(height: 16.h),
            Text(
              'Make sure you are connected to WiFi or mobile data.',
              style: TextStyle(color: Colors.grey, fontSize: 12.sp),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: Colors.white, fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }

  void _playSong(BuildContext context, Song song, List<Song> playlist, int index) {
    final player = Provider.of<PlayerController>(context, listen: false);
    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
    Song? playableSong = _findPlayableDownloadedSong(song, downloadProvider);

    if (playableSong != null) {
      _playDownloadedSong(context, playableSong);
      return;
    }
    if (!_hasInternetConnection) {
      _showCannotPlaySongDialog(song);
      return;
    }
    _playOnlineSong(context, song, playlist, index);
  }

  Song? _findPlayableDownloadedSong(Song song, DownloadProvider downloadProvider) {
    final cachedPath = _songIdToAudioPath[song.id];
    if (cachedPath != null && cachedPath.isNotEmpty) {
      final file = File(cachedPath);
      if (file.existsSync()) {
        return song.copyWith(localAudioPath: cachedPath);
      } else {
        _songIdToAudioPath.remove(song.id);
        _audioFileCache.remove(cachedPath);
      }
    }

    if (song.localAudioPath != null && song.localAudioPath!.isNotEmpty) {
      final file = File(song.localAudioPath!);
      if (file.existsSync()) {
        _songIdToAudioPath[song.id] = song.localAudioPath!;
        _audioFileCache[song.localAudioPath!] = true;
        return song;
      } else {
      }
    }

    if (song.localAudioPath != null && song.localAudioPath!.isNotEmpty) {
      final cachedExists = _audioFileCache[song.localAudioPath!];
      if (cachedExists == true) {
        final file = File(song.localAudioPath!);
        if (file.existsSync()) {
          return song;
        } else {
          _audioFileCache[song.localAudioPath!] = false;
        }
      }
    }

    try {
      for (final downloadedSong in downloadProvider.downloadedSongs) {
        if (downloadedSong.id == song.id) {
          final downloadedCachedPath = _songIdToAudioPath[downloadedSong.id];
          if (downloadedCachedPath != null) {
            final file = File(downloadedCachedPath);
            if (file.existsSync()) {
              return downloadedSong.copyWith(localAudioPath: downloadedCachedPath);
            }
          }

          if (downloadedSong.localAudioPath != null && downloadedSong.localAudioPath!.isNotEmpty) {
            final file = File(downloadedSong.localAudioPath!);
            if (file.existsSync()) {
              _songIdToAudioPath[song.id] = downloadedSong.localAudioPath!;
              _audioFileCache[downloadedSong.localAudioPath!] = true;
              return downloadedSong;
            }
          }
        }
      }
    } catch (e) {
    }

    try {
      for (final downloadedSong in downloadProvider.downloadedSongs) {
        if (downloadedSong.title == song.title && downloadedSong.artist == song.artist) {
          final downloadedCachedPath = _songIdToAudioPath[downloadedSong.id];
          if (downloadedCachedPath != null) {
            final file = File(downloadedCachedPath);
            if (file.existsSync()) {
              return downloadedSong.copyWith(localAudioPath: downloadedCachedPath);
            }
          }

          if (downloadedSong.localAudioPath != null && downloadedSong.localAudioPath!.isNotEmpty) {
            final file = File(downloadedSong.localAudioPath!);
            if (file.existsSync()) {
              _songIdToAudioPath[song.id] = downloadedSong.localAudioPath!;
              _audioFileCache[downloadedSong.localAudioPath!] = true;
              return downloadedSong.copyWith(localAudioPath: downloadedSong.localAudioPath);
            }
          }
        }
      }
    } catch (e) {
    }

    return null;
  }

  void _playOnlineSong(BuildContext context, Song song, List<Song> playlist, int index) {
    final player = Provider.of<PlayerController>(context, listen: false);

    if (player.isSongPlaying(song)) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FullScreenPlayer(),
        ),
      );
    } else if (player.isCurrentSong(song) && !player.isPlaying) {
      player.play().then((_) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FullScreenPlayer(),
          ),
        );
      });
    } else {
      player.playPlaylist(playlist, startIndex: index);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FullScreenPlayer(),
        ),
      );
    }
  }

  void _playDownloadedSong(BuildContext context, Song song) {
    final player = Provider.of<PlayerController>(context, listen: false);
    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);

    String? audioPath = song.localAudioPath;

    if (audioPath!.isEmpty) {
      audioPath = _songIdToAudioPath[song.id];
    }

    if (audioPath == null || audioPath.isEmpty) {
      _showCannotPlaySongDialog(song);
      return;
    }

    final file = File(audioPath);
    if (!file.existsSync()) {
      final alternativePath = _findAlternativeAudioPath(song);
      if (alternativePath != null) {
        final alternativeFile = File(alternativePath);
        if (alternativeFile.existsSync()) {
          audioPath = alternativePath;
          _songIdToAudioPath[song.id] = alternativePath;
          _audioFileCache[alternativePath] = true;
        } else {
          _showCannotPlaySongDialog(song);
          return;
        }
      } else {
        _showCannotPlaySongDialog(song);
        return;
      }
    }

    final verifiedSong = song.copyWith(localAudioPath: audioPath);
    final downloadedSongs = downloadProvider.downloadedSongs;
    final currentIndex = downloadedSongs.indexWhere((s) => s.id == song.id);

    if (player.isCurrentSong(verifiedSong) && player.isPlaying) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FullScreenPlayer(),
        ),
      );
      return;
    }

    player.playDownloadedSong(
        verifiedSong,
        playlist: downloadedSongs,
        index: currentIndex
    ).then((_) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FullScreenPlayer(),
        ),
      );
    }).catchError((e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to play: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    });
  }

  String? _findAlternativeAudioPath(Song song) {
    final cachedPath = _songIdToAudioPath[song.id];
    if (cachedPath != null && cachedPath.isNotEmpty) {
      final file = File(cachedPath);
      if (file.existsSync()) {
        return cachedPath;
      }
    }

    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
    for (final downloadedSong in downloadProvider.downloadedSongs) {
      if (downloadedSong.id == song.id && downloadedSong.localAudioPath != null) {
        final file = File(downloadedSong.localAudioPath!);
        if (file.existsSync()) {
          return downloadedSong.localAudioPath;
        }
      }
    }

    return null;
  }

  void _showCannotPlaySongDialog(Song song) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8.w),
            Text('Cannot Play Song', style: TextStyle(color: Colors.white, fontSize: 18.sp)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Unable to play "${song.title}"',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16.sp),
            ),
            SizedBox(height: 12.h),
            Text(
              'The downloaded file could not be found. This might happen if:',
              style: TextStyle(color: Colors.white70, fontSize: 14.sp),
            ),
            SizedBox(height: 8.h),
            Text(
              '• The file was deleted or moved\n'
                  '• There was a storage permission issue\n'
                  '• The download was incomplete',
              style: TextStyle(color: Colors.grey, fontSize: 12.sp),
            ),
            SizedBox(height: 12.h),
            if (!_hasInternetConnection)
              Text(
                'No internet connection - cannot stream online version',
                style: TextStyle(color: Colors.orange, fontSize: 12.sp),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: Colors.white, fontSize: 14.sp)),
          ),
          if (_hasInternetConnection)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
                _redownloadSong(song, downloadProvider, context);
              },
              child: Text('REDOWNLOAD', style: TextStyle(color: Colors.orange, fontSize: 14.sp)),
            ),
        ],
      ),
    );
  }

  bool _isSongPlaying(PlayerController player, Song song) {
    return player.currentSong?.id == song.id && player.isPlaying;
  }

  bool _isSongLoaded(PlayerController player, Song song) {
    return player.currentSong?.id == song.id;
  }

  Widget _buildPlayingIndicator(PlayerController player, Song song) {
    if (!_isSongPlaying(player, song)) {
      return const SizedBox.shrink();
    }

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildEqualizerBar(0),
            SizedBox(width: 2.w),
            _buildEqualizerBar(1),
            SizedBox(width: 2.w),
            _buildEqualizerBar(2),
          ],
        );
      },
    );
  }

  Widget _buildEqualizerBar(int index) {
    final double animationValue = _animationController.value;
    final double height = 4.h + (4.h * ((animationValue + index * 0.2) % 1));

    return Container(
      width: 3.w,
      height: height,
      color: Colors.red,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Custom AppBar - MATCHING NEW RELEASES SCREEN
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                children: [
                  // Back button
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white, size: 20.w),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                  SizedBox(width: 8.w),

                  // Title
                  Expanded(
                    child: Text(
                      'My Music',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Home button
                  IconButton(
                    icon: Icon(
                      Icons.home,
                      color: _hasInternetConnection ? Colors.white : Colors.grey,
                      size: 20.w,
                    ),
                    onPressed: _navigateToDashboard,
                    tooltip: 'Go to Dashboard',
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                  SizedBox(width: 8.w),

                  // View toggle button
                  IconButton(
                    icon: Icon(
                      _isGridView ? Icons.list : Icons.grid_view,
                      color: Colors.white,
                      size: 20.w,
                    ),
                    onPressed: _toggleView,
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                  SizedBox(width: 8.w),

                  // Refresh button
                  IconButton(
                    icon: _isRefreshing
                        ? SizedBox(
                      width: 20.w,
                      height: 20.h,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.w,
                        color: Colors.white,
                      ),
                    )
                        : Icon(Icons.refresh, color: Colors.white, size: 20.w),
                    onPressed: _isRefreshing ? null : _refreshDownloads,
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshDownloads,
                color: Colors.red,
                backgroundColor: Colors.black,
                child: _buildDownloadsContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadsContent() {
    return Consumer<DownloadProvider>(
      builder: (context, downloadProvider, child) {
        final displaySongs = downloadProvider.getDisplaySongs();
        final shouldShowApiSongs = downloadProvider.shouldShowApiSongs;
        final downloadedSongs = downloadProvider.downloadedSongs;
        final apiDownloadSongs = downloadProvider.apiDownloadSongs;
        final hasInternetConnection = downloadProvider.hasInternetConnection;
        final effectiveShowApiSongs = hasInternetConnection ? shouldShowApiSongs : false;
        final hasDownloadedSongs = downloadedSongs.isNotEmpty;

        if (_isInitialLoading) {
          return _buildInitialLoading();
        }

        if (_isRefreshing && displaySongs.isEmpty) {
          return _buildInitialLoading();
        }

        final shouldShowDownloadedSongs = hasDownloadedSongs && !effectiveShowApiSongs;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                margin: EdgeInsets.all(16.w),
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              effectiveShowApiSongs
                                  ? 'Available for Download'
                                  : 'Downloaded Songs',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 14.sp,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              shouldShowDownloadedSongs
                                  ? '${downloadedSongs.length} songs'
                                  : '${displaySongs.length} songs',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        if (hasInternetConnection && apiDownloadSongs.isNotEmpty)
                          Row(
                            children: [
                              if (effectiveShowApiSongs)
                                GestureDetector(
                                  onTap: _toggleAvailableSongs,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(color: Colors.green),
                                    ),
                                    child: Text(
                                      'Downloaded',
                                      style: TextStyle(
                                        color: Colors.green,
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              SizedBox(width: 8.w),
                              if (!effectiveShowApiSongs && hasDownloadedSongs)
                                GestureDetector(
                                  onTap: _toggleAvailableSongs,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(color: Colors.orange),
                                    ),
                                    child: Text(
                                      'Available',
                                      style: TextStyle(
                                        color: Colors.orange,
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    if (!hasInternetConnection)
                      Padding(
                        padding: EdgeInsets.only(top: 8.h),
                        child: Row(
                          children: [
                            Icon(Icons.wifi_off, color: Colors.orange, size: 16.w),
                            SizedBox(width: 8.w),
                            Text(
                              'Offline Mode - Playing downloaded songs only',
                              style: TextStyle(
                                color: Colors.orange,
                                fontSize: 12.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            if (_isRefreshing && displaySongs.isNotEmpty)
              _isGridView
                  ? _buildSkeletonGrid()
                  : _buildSkeletonList(),

            if (shouldShowDownloadedSongs && !_isRefreshing)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
                  child: Row(
                    children: [
                      Icon(Icons.download_done, color: Colors.green, size: 20.w),
                      SizedBox(width: 8.w),
                      Text(
                        'Your Downloads (${downloadedSongs.length})',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (shouldShowDownloadedSongs && !_isRefreshing)
              _isGridView
                  ? _buildSongsGrid(downloadedSongs, downloadProvider, false)
                  : _buildSongsList(downloadedSongs, downloadProvider, false),

            if (effectiveShowApiSongs && hasInternetConnection && !_isRefreshing)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
                  child: Row(
                    children: [
                      Icon(Icons.download, color: Colors.orange, size: 20.w),
                      SizedBox(width: 8.w),
                      Text(
                        'Available for Download (${apiDownloadSongs.length})',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (effectiveShowApiSongs && hasInternetConnection && !_isRefreshing)
              _isGridView
                  ? _buildSongsGrid(apiDownloadSongs, downloadProvider, true)
                  : _buildSongsList(apiDownloadSongs, downloadProvider, true),

            if (displaySongs.isEmpty && !_isRefreshing)
              SliverFillRemaining(
                child: _buildEmptyDownloads(downloadProvider),
              ),

            SliverToBoxAdapter(
              child: SizedBox(height: 20.h),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInitialLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 60.w,
            height: 60.h,
            child: CircularProgressIndicator(
              strokeWidth: 3.w,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            'Loading your music...',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 16.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonList() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
            (context, index) {
          return _buildSkeletonListItem();
        },
        childCount: 6,
      ),
    );
  }

  Widget _buildSkeletonGrid() {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 12.h,
          childAspectRatio: 0.75,
        ),
        delegate: SliverChildBuilderDelegate(
              (context, index) {
            return _buildSkeletonGridItem();
          },
          childCount: 4,
        ),
      ),
    );
  }

  Widget _buildSkeletonListItem() {
    return Card(
      color: Colors.grey[900],
      margin: EdgeInsets.symmetric(vertical: 4.h, horizontal: 16.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            Container(
              width: 50.w,
              height: 50.h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.r),
                color: Colors.grey[800],
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 16.h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4.r),
                      color: Colors.grey[800],
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Container(
                    width: 120.w,
                    height: 12.h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4.r),
                      color: Colors.grey[800],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonGridItem() {
    return Card(
      color: Colors.grey[900],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(12.r)),
              child: Container(
                color: Colors.grey[800],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(8.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 14.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4.r),
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 6.h),
                Container(
                  width: 80.w,
                  height: 10.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4.r),
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSongsList(List<Song> songs, DownloadProvider downloadProvider, bool isFromApi) {
    return Consumer<PlayerController>(
      builder: (context, player, child) {
        return SliverList(
          delegate: SliverChildBuilderDelegate(
                (context, index) {
              final song = songs[index];
              return _buildSongListItem(song, downloadProvider, isFromApi, player, songs, index);
            },
            childCount: songs.length,
          ),
        );
      },
    );
  }

  // UPDATED: Grid View to match NewReleasesScreen layout
// UPDATED: Grid View to match NewReleasesScreen layout with fixed 3 columns
  Widget _buildSongsGrid(List<Song> songs, DownloadProvider downloadProvider, bool isFromApi) {
    return SliverToBoxAdapter(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final isLandscape = screenWidth > constraints.maxHeight;
          final isTablet = screenWidth > 600;

          // FIXED: Always use 3 columns for mobile portrait, 4 for landscape
          // Tablet: 5 portrait, 6 landscape (SAME AS NEW RELEASES)
          int crossAxisCount;
          if (isTablet) {
            crossAxisCount = isLandscape ? 6 : 5; // Tablet: 5 portrait, 6 landscape
          } else {
            // FIXED: Mobile always uses 3 columns portrait, 4 landscape
            crossAxisCount = isLandscape ? 4 : 3;
          }

          // Calculate card height based on screen width
          final spacing = isTablet ? 16.w : 12.w;
          final padding = isTablet ? 16.w : 12.w;
          final availableWidth = screenWidth - (2 * padding) - (spacing * (crossAxisCount - 1));
          final itemWidth = availableWidth / crossAxisCount;
          final itemHeight = itemWidth * 1.3; // Slightly taller for better content display

          return Container(
            color: Colors.black,
            padding: EdgeInsets.all(padding),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                childAspectRatio: itemWidth / itemHeight,
              ),
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                return Consumer<PlayerController>(
                  builder: (context, player, child) {
                    return _buildSongGridItem(song, index, songs, downloadProvider, isFromApi, player, isTablet);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  // UPDATED: Grid Item Design to match NewReleasesScreen
  Widget _buildSongGridItem(Song song, int index, List<Song> songs, DownloadProvider downloadProvider, bool isFromApi, PlayerController player, bool isTablet) {
    final isPlaying = _isSongPlaying(player, song);
    final isLoaded = _isSongLoaded(player, song);
    final isDownloading = downloadProvider.isDownloading(song.id);
    final isAlreadyDownloaded = !isFromApi || downloadProvider.downloadedSongs.any((downloadedSong) => downloadedSong.id == song.id);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isTablet ? 16.r : 14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 8.r,
            spreadRadius: 1.r,
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isTablet ? 16.r : 14.r),
        child: Stack(
          children: [
            // Background Image
            Positioned.fill(
              child: _buildSongImage(song),
            ),

            // Dark overlay for better text readability
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.2),
                      Colors.black.withOpacity(0.4),
                      Colors.black.withOpacity(0.7),
                      Colors.black.withOpacity(0.9),
                    ],
                    stops: [0.0, 0.3, 0.6, 0.8, 1.0],
                  ),
                ),
              ),
            ),

            // Playing overlay
            if (isPlaying)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.6),
                  child: Center(
                    child: AnimatedWaveform(
                      color: Colors.red,
                      size: isTablet ? 50.w : 40.w,
                    ),
                  ),
                ),
              ),

            // Loaded but not playing overlay
            if (isLoaded && !isPlaying)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.4),
                  child: Center(
                    child: Icon(
                      Icons.music_note,
                      color: Colors.white,
                      size: isTablet ? 50.w : 40.w,
                    ),
                  ),
                ),
              ),

            // Content on top of image
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(isTablet ? 14.w : 12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top row with price/badges and download indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Price badge for downloaded songs, Download button for API songs
                        if (!isFromApi)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isTablet ? 10.w : 8.w,
                              vertical: isTablet ? 6.h : 5.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              '£${song.price.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isTablet ? 12.sp : 11.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else if (isAlreadyDownloaded)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isTablet ? 10.w : 8.w,
                              vertical: isTablet ? 6.h : 5.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Icon(
                              Icons.check,
                              color: Colors.white,
                              size: isTablet ? 14.w : 12.w,
                            ),
                          )
                        else if (isDownloading)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isTablet ? 10.w : 8.w,
                                vertical: isTablet ? 6.h : 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: SizedBox(
                                width: isTablet ? 14.w : 12.w,
                                height: isTablet ? 14.w : 12.w,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.w,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isTablet ? 10.w : 8.w,
                                vertical: isTablet ? 6.h : 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.8),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Icon(
                                Icons.download,
                                color: Colors.orange,
                                size: isTablet ? 14.w : 12.w,
                              ),
                            ),

                        // Badges - N, I, E (only for downloaded songs)
                        if (!isFromApi)
                          Row(
                            children: [
                              // New release badge - N
                              if (song.isNewRelease)
                                Container(
                                  margin: EdgeInsets.only(left: 4.w),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isTablet ? 8.w : 6.w,
                                    vertical: isTablet ? 6.h : 5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Colors.green.shade600, Colors.green.shade400],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: Text(
                                    'N',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isTablet ? 12.sp : 11.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              // Instrumental badge - I
                              if (song.isInstrumental)
                                Container(
                                  margin: EdgeInsets.only(left: 4.w),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isTablet ? 8.w : 6.w,
                                    vertical: isTablet ? 6.h : 5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Colors.purple.shade600, Colors.purpleAccent],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: Text(
                                    'I',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isTablet ? 12.sp : 11.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              // Explicit badge - E
                              if (song.isExplicit)
                                Container(
                                  margin: EdgeInsets.only(left: 4.w),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isTablet ? 8.w : 6.w,
                                    vertical: isTablet ? 6.h : 5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.9),
                                    borderRadius: BorderRadius.circular(8.r),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.red.withOpacity(0.3),
                                        blurRadius: 3.r,
                                        offset: Offset(0, 2.h),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    'E',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isTablet ? 12.sp : 11.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),

                    // Bottom content area - Just title now
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title with playing indicator
                        Row(
                          children: [
                            if (isPlaying)
                              Icon(
                                Icons.play_arrow,
                                color: Colors.red,
                                size: isTablet ? 16.w : 14.w,
                              ),
                            if (isLoaded && !isPlaying)
                              Icon(
                                Icons.music_note,
                                color: Colors.white,
                                size: isTablet ? 16.w : 14.w,
                              ),
                            if (isPlaying || (isLoaded && !isPlaying))
                              SizedBox(width: isTablet ? 8.w : 6.w),
                            Expanded(
                              child: Text(
                                song.title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isTablet ? 15.sp : 13.sp,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: isTablet ? 8.h : 6.h),

                        // No artist name or play counts - CLEAN DESIGN LIKE NEW RELEASES
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Tap overlay
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    if (isFromApi) {
                      final isAlreadyDownloaded = downloadProvider.downloadedSongs.any((downloadedSong) => downloadedSong.id == song.id);
                      _handleDownloadAction(song, downloadProvider, context, isAlreadyDownloaded);
                    } else {
                      _playSong(context, song, songs, index);
                    }
                  },
                  splashColor: Colors.white.withOpacity(0.1),
                  highlightColor: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongListItem(Song song, DownloadProvider downloadProvider, bool isFromApi, PlayerController player, List<Song> songs, int index) {
    final isDownloading = downloadProvider.isDownloading(song.id);
    final hasError = downloadProvider.getDownloadError(song.id) != null;
    final isCurrentSong = player.currentSong?.id == song.id;
    final isPlaying = _isSongPlaying(player, song);
    final isAlreadyDownloaded = downloadProvider.downloadedSongs.any((downloadedSong) => downloadedSong.id == song.id);

    return Card(
      color: isCurrentSong ? Colors.grey[800] : Colors.grey[900],
      margin: EdgeInsets.symmetric(vertical: 4.h, horizontal: 16.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
        side: BorderSide(
          color: isCurrentSong ? Colors.red : Colors.transparent,
          width: isCurrentSong ? 2.0 : 0.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: () {
          if (isFromApi) {
            _handleDownloadAction(song, downloadProvider, context, isAlreadyDownloaded);
          } else {
            _playSong(context, song, songs, index);
          }
        },
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              SizedBox(
                width: 50.w,
                height: 50.h,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8.r),
                        color: Colors.grey[800],
                      ),
                      child: _buildSongImage(song),
                    ),
                    if (isCurrentSong)
                      Positioned(
                        top: -4.h,
                        right: -4.w,
                        child: Container(
                          padding: EdgeInsets.all(2.w),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.music_note,
                            color: Colors.white,
                            size: 12.w,
                          ),
                        ),
                      ),
                    if (!isFromApi && isAlreadyDownloaded)
                      Positioned(
                        bottom: -4.h,
                        right: -4.w,
                        child: Container(
                          padding: EdgeInsets.all(2.w),
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 12.w,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              SizedBox(width: 12.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            song.title,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.sp,
                              fontWeight: isCurrentSong ? FontWeight.bold : FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isPlaying)
                          Padding(
                            padding: EdgeInsets.only(left: 8.w),
                            child: _buildPlayingIndicator(player, song),
                          ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      song.artist,
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (song.category != null && song.category!.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Text(
                        song.category!,
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12.sp,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (isFromApi && isAlreadyDownloaded)
                      Padding(
                        padding: EdgeInsets.only(top: 4.h),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green, size: 12.w),
                            SizedBox(width: 4.w),
                            Text(
                              'Already Downloaded',
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: 11.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              SizedBox(width: 12.w),

              if (isFromApi)
                _buildDownloadButton(song, downloadProvider, context, isFromApi, isAlreadyDownloaded)
              else
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red, size: 24.w),
                  onPressed: () => _deleteSong(song, downloadProvider, context),
                  tooltip: 'Delete',
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSongImage(Song song) {
    final imagePath = song.effectiveImagePath;
    final isLocalFile = song.hasLocalImage;

    if (isLocalFile && imagePath.isNotEmpty) {
      final bool? cachedResult = _imageCache[imagePath];
      if (cachedResult == true) {
        return Image.file(
          File(imagePath),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            return _buildPlaceholderImage();
          },
        );
      } else {
        return _buildPlaceholderImage();
      }
    } else if (imagePath.isNotEmpty && (imagePath.startsWith('http') || imagePath.startsWith('https'))) {
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholderImage();
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                  : null,
            ),
          );
        },
      );
    } else {
      return _buildPlaceholderImage();
    }
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: Colors.grey[800],
      child: Icon(Icons.music_note, color: Colors.white, size: 24.w),
    );
  }

  Widget _buildDownloadButton(Song song, DownloadProvider downloadProvider, BuildContext context, bool isFromApi, bool isAlreadyDownloaded) {
    final isDownloading = downloadProvider.isDownloading(song.id);
    final hasError = downloadProvider.getDownloadError(song.id) != null;

    if (isAlreadyDownloaded) {
      return IconButton(
        icon: Icon(Icons.check_circle, color: Colors.green, size: 24.w),
        onPressed: () {
          _showAlreadyDownloadedSnackbar(song);
        },
        tooltip: 'Already Downloaded',
      );
    } else if (isDownloading) {
      return SizedBox(
        width: 24.w,
        height: 24.h,
        child: CircularProgressIndicator(
          strokeWidth: 2.w,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
        ),
      );
    } else if (hasError) {
      return IconButton(
        icon: Icon(Icons.error, color: Colors.red, size: 24.w),
        onPressed: () {
          downloadProvider.clearError(song.id);
          _redownloadSong(song, downloadProvider, context);
        },
        tooltip: 'Retry Download',
      );
    } else {
      return IconButton(
        icon: Icon(Icons.download, color: Colors.orange, size: 24.w),
        onPressed: () => _redownloadSong(song, downloadProvider, context),
        tooltip: 'Download',
      );
    }
  }

  void _handleDownloadAction(Song song, DownloadProvider downloadProvider, BuildContext context, bool isAlreadyDownloaded) {
    if (isAlreadyDownloaded) {
      _showAlreadyDownloadedSnackbar(song);
    } else {
      _redownloadSong(song, downloadProvider, context);
    }
  }

  void _showAlreadyDownloadedSnackbar(Song song) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20.w),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                '"${song.title}" is already downloaded',
                style: TextStyle(color: Colors.white, fontSize: 14.sp),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(16.w),
      ),
    );
  }

  Widget _buildEmptyDownloads(DownloadProvider downloadProvider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.download, size: 64.w, color: Colors.grey),
          SizedBox(height: 16.h),
          Text(
            'No downloads yet',
            style: TextStyle(color: Colors.grey, fontSize: 18.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            'Download songs to listen offline',
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
          SizedBox(height: 20.h),

          if (_hasInternetConnection && downloadProvider.apiDownloadSongs.isNotEmpty)
            Column(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                  ),
                  onPressed: () {
                    downloadProvider.toggleShowApiSongs();
                  },
                  child: Text('View Available Songs (${downloadProvider.apiDownloadSongs.length})', style: TextStyle(fontSize: 14.sp)),
                ),
                SizedBox(height: 12.h),
              ],
            ),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            ),
            onPressed: _refreshDownloads,
            child: Text('Refresh', style: TextStyle(fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }

  void _redownloadSong(Song song, DownloadProvider downloadProvider, BuildContext context) {
    if (!_hasInternetConnection) {
      _showTemporaryNoInternetSnackbar();
      return;
    }

    downloadProvider.redownloadSong(
      song: song,
      context: context,
    );
  }

  void _deleteSong(Song song, DownloadProvider downloadProvider, BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: Text('Delete Download', style: TextStyle(color: Colors.white, fontSize: 18.sp)),
        content: Text(
          'Are you sure you want to delete "${song.title}"?',
          style: TextStyle(color: Colors.white70, fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL', style: TextStyle(color: Colors.white, fontSize: 14.sp)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);

              final isLastDownloadedSong = downloadProvider.downloadedSongs.length == 1;

              downloadProvider.deleteDownloadedSong(song);

              if (song.localImagePath != null && song.localImagePath!.isNotEmpty) {
                _imageCache.remove(song.localImagePath);
              }
              if (song.localAudioPath != null && song.localAudioPath!.isNotEmpty) {
                _audioFileCache.remove(song.localAudioPath);
              }
              _songIdToAudioPath.remove(song.id);

              if (isLastDownloadedSong && _hasInternetConnection) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  downloadProvider.toggleShowApiSongs();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Switched to available songs'),
                      backgroundColor: Colors.blue,
                      duration: Duration(seconds: 2),
                    ),
                  );
                });
              }
            },
            child: Text('DELETE', style: TextStyle(color: Colors.red, fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }
}

// Animated Waveform Widget - SAME AS NEW RELEASES
class AnimatedWaveform extends StatefulWidget {
  final Color color;
  final double size;

  const AnimatedWaveform({
    Key? key,
    required this.color,
    required this.size,
  }) : super(key: key);

  @override
  _AnimatedWaveformState createState() => _AnimatedWaveformState();
}

class _AnimatedWaveformState extends State<AnimatedWaveform> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: WaveformPainter(
            animationValue: _animation.value,
            color: widget.color,
          ),
        );
      },
    );
  }
}

class WaveformPainter extends CustomPainter {
  final double animationValue;
  final Color color;

  WaveformPainter({
    required this.animationValue,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..strokeWidth = 2.0;

    final centerY = size.height / 2;
    final barWidth = size.width / 12;
    final maxBarHeight = size.height * 0.8;

    // Draw 5 animated bars
    for (int i = 0; i < 5; i++) {
      final x = barWidth * 2 + i * barWidth * 2;
      final barHeight = maxBarHeight * _getBarHeight(i, animationValue);
      final top = centerY - barHeight / 2;
      final bottom = centerY + barHeight / 2;

      canvas.drawRect(
        Rect.fromPoints(
          Offset(x, top),
          Offset(x + barWidth, bottom),
        ),
        paint,
      );
    }
  }

  double _getBarHeight(int index, double animationValue) {
    // Different bars peak at different times for wave effect
    switch (index) {
      case 0:
        return (animationValue * 0.7 + 0.3);
      case 1:
        return (animationValue * 0.9 + 0.1);
      case 2:
        return animationValue;
      case 3:
        return (animationValue * 0.8 + 0.2);
      case 4:
        return (animationValue * 0.6 + 0.4);
      default:
        return animationValue;
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color;
  }
}