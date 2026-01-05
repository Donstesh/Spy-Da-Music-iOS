import 'dart:async' show Timer, StreamSubscription, scheduleMicrotask, unawaited;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/services/auth_service.dart';
import 'package:spyda_music/services/download_service.dart';

class PlayerController with ChangeNotifier {
  // ============================================================
  // ✅ SINGLETON (prevents duplicate controllers/listeners)
  // ============================================================
  static PlayerController? _singleton;
  static PlayerController? _instance;

  bool _didInit = false;
  final GlobalKey<NavigatorState> navigatorKey;

  factory PlayerController({required GlobalKey<NavigatorState> navigatorKey}) {
    _singleton ??= PlayerController._internal(navigatorKey: navigatorKey);
    return _singleton!;
  }

  PlayerController._internal({required this.navigatorKey}) {
    _instance = this;
    _initOnce();
  }

  // ============================================================
  // Core
  // ============================================================
  final AudioPlayer _player = AudioPlayer();
  final ApiService _apiService = ApiService();
  final DownloadService _downloadService = DownloadService();

  Song? _currentSong;
  List<Song> _playlist = [];
  int _currentIndex = -1;

  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isInitialLoad = false;
  bool _isOfflineMode = false;

  bool _isFavorite = false;
  bool _isFavoriteLoading = false;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _error;

  // ============================================================
  // ✅ Image caching
  // ============================================================
  final Map<String, String> _cachedImages = {};

  // ============================================================
  // ✅ Audio header cache (avoid slow auth on every play)
  // ============================================================
  Map<String, String>? _cachedAudioHeaders;
  DateTime? _cachedAudioHeadersAt;
  static const Duration _headersTtl = Duration(hours: 6);

  // ============================================================
  // ✅ AudioSource cache (HUGE speedup for big playlists)
  // ============================================================
  final Map<String, AudioSource> _netSourceCache = {};
  final Map<String, AudioSource> _localSourceCache = {};
  int _headersFingerprint = 0;

  // ============================================================
  // ✅ Playlist source caching (FAST next/prev)
  // ============================================================
  ConcatenatingAudioSource? _playlistSource;
  int _playlistHashKey = 0;

  // ============================================================
  // Notifications
  // ============================================================
  static const int _notificationId = 1;
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
  FlutterLocalNotificationsPlugin();

  static const String _actionPlay = 'play';
  static const String _actionPause = 'pause';
  static const String _actionNext = 'next';
  static const String _actionPrev = 'prev';
  static const String _actionClose = 'close';

  bool _isNotificationInitialized = false;

  String? _lastNotificationSongId;
  bool _lastNotificationPlayingState = false;
  Timer? _notificationUpdateDebounce;

  Timer? _positionNotifyThrottle;
  static const Duration _positionNotifyInterval = Duration(milliseconds: 250);

  bool _notifyScheduled = false;

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<int?>? _indexSub;

  // ============================================================
  // Init
  // ============================================================
  void _initOnce() {
    if (_didInit) return;
    _didInit = true;

    unawaited(_initNotifications());
    unawaited(_loadCachedImages());
    unawaited(_warmAudioHeaders());

    _setupListeners();
  }

  Future<void> _warmAudioHeaders() async {
    try {
      await _getAudioHeadersCached(forceRefresh: false);
    } catch (_) {}
  }

  // ============================================================
  // Getters
  // ============================================================
  bool get isLoading => _isLoading;
  Song? get currentSong => _currentSong;
  List<Song> get playlist => _playlist;
  int get currentIndex => _currentIndex;

  bool get isPlaying => _isPlaying;
  bool get isFavorite => _isFavorite;
  bool get isFavoriteLoading => _isFavoriteLoading;

  Duration get position => _position;
  Duration get duration => _duration;

  String? get error => _error;

  bool get hasNext => _currentIndex >= 0 && _currentIndex < _playlist.length - 1;
  bool get hasPrevious => _currentIndex > 0;

  bool get isInitialLoad => _isInitialLoad;
  bool get isOfflineMode => _isOfflineMode;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  // ============================================================
  // Notify helpers
  // ============================================================
  void _scheduleNotify() {
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    scheduleMicrotask(() {
      _notifyScheduled = false;
      if (hasListeners) notifyListeners();
    });
  }

  void _setError(String? value) {
    if (_error == value) return;
    _error = value;
    _scheduleNotify();
  }

  void _setLoading(bool value) {
    if (_isLoading == value) return;
    _isLoading = value;
    _scheduleNotify();
  }

  void _setInitialLoad(bool value) {
    if (_isInitialLoad == value) return;
    _isInitialLoad = value;
    _scheduleNotify();
  }

  void _setPlaying(bool value) {
    if (_isPlaying == value) return;
    _isPlaying = value;
    _scheduleNotify();
  }

  void _setOfflineMode(bool value) {
    if (_isOfflineMode == value) return;
    _isOfflineMode = value;
    _scheduleNotify();
  }

  void _setCurrentSongByIndex(int index) {
    if (index < 0 || index >= _playlist.length) return;

    _currentIndex = index;
    final song = _playlist[index];

    if (_currentSong?.id != song.id) {
      _currentSong = song;
      _lastNotificationSongId = null;

      _scheduleNotify();
      _updateNotification();

      // never block playback
      unawaited(_checkFavoriteStatus());

      // never block playback
      if (song.image.isNotEmpty && !_isOfflineMode) {
        unawaited(_downloadAndCacheImage(song));
      }
    }
  }

  // ============================================================
  // Cached images API (required by UI)
  // ============================================================
  String? getCachedImagePath(String songId) => _cachedImages[songId];

  String getImageForSong(Song song) {
    final cachedPath = getCachedImagePath(song.id);
    if (cachedPath != null && File(cachedPath).existsSync()) return cachedPath;

    if (song.hasLocalImage &&
        song.localImagePath != null &&
        song.localImagePath!.isNotEmpty) {
      final localFile = File(song.localImagePath!);
      if (localFile.existsSync()) return song.localImagePath!;
    }

    return song.image;
  }

  Future<void> _loadCachedImages() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imageDir = Directory('${directory.path}/cached_images');
      if (!await imageDir.exists()) return;

      final files = imageDir.listSync();
      for (final entity in files) {
        if (entity is File && entity.path.endsWith('.jpg')) {
          final name = entity.uri.pathSegments.last;
          final songId = name.replaceAll('image_', '').replaceAll('.jpg', '');
          _cachedImages[songId] = entity.path;
        }
      }
    } catch (_) {}
  }

  Future<String?> _downloadAndCacheImage(Song song) async {
    if (song.image.isEmpty) return null;

    try {
      final existing = _cachedImages[song.id];
      if (existing != null) {
        final f = File(existing);
        if (await f.exists()) return existing;
        _cachedImages.remove(song.id);
      }

      final response = await http.get(Uri.parse(song.image));
      if (response.statusCode != 200) return null;

      final directory = await getApplicationDocumentsDirectory();
      final imageDir = Directory('${directory.path}/cached_images');
      if (!await imageDir.exists()) await imageDir.create(recursive: true);

      final file = File('${imageDir.path}/image_${song.id}.jpg');
      await file.writeAsBytes(response.bodyBytes);

      _cachedImages[song.id] = file.path;
      return file.path;
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // Notifications
  // ============================================================
  Future<void> _initNotifications() async {
    if (_isNotificationInitialized) return;

    const AndroidInitializationSettings initAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    await _notificationsPlugin.initialize(
      const InitializationSettings(android: initAndroid),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _handleNotificationAction(response.actionId ?? 'notification_tap');
      },
      onDidReceiveBackgroundNotificationResponse:
      _handleBackgroundNotificationResponse,
    );

    await _createNotificationChannel();
    _isNotificationInitialized = true;
  }

  @pragma('vm:entry-point')
  static void _handleBackgroundNotificationResponse(
      NotificationResponse response) {
    Timer(const Duration(milliseconds: 250), () {
      _instance?._handleNotificationAction(
          response.actionId ?? 'notification_tap');
    });
  }

  void _handleNotificationAction(String actionId) {
    switch (actionId) {
      case _actionPlay:
        if (!_isPlaying) play();
        break;
      case _actionPause:
        if (_isPlaying) pause();
        break;
      case _actionNext:
        if (hasNext) playNext();
        break;
      case _actionPrev:
        if (hasPrevious) playPrevious();
        break;
      case _actionClose:
        stop();
        break;
      default:
        break;
    }
  }

  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'music_channel',
      'Music Controls',
      description: 'Music playback controls',
      importance: Importance.low,
      playSound: false,
      showBadge: false,
      enableVibration: false,
      enableLights: false,
    );

    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
    }
  }

  List<AndroidNotificationAction> _buildNotificationActions() {
    return <AndroidNotificationAction>[
      const AndroidNotificationAction(_actionPrev, 'Previous',
          showsUserInterface: false),
      AndroidNotificationAction(
        _isPlaying ? _actionPause : _actionPlay,
        _isPlaying ? 'Pause' : 'Play',
        showsUserInterface: false,
      ),
      const AndroidNotificationAction(_actionNext, 'Next',
          showsUserInterface: false),
      const AndroidNotificationAction(_actionClose, 'Close',
          showsUserInterface: false),
    ];
  }

  Future<void> _updateNotification() async {
    if (!_isNotificationInitialized) return;
    final song = _currentSong;
    if (song == null) return;

    if (song.id == _lastNotificationSongId &&
        _isPlaying == _lastNotificationPlayingState) return;

    _notificationUpdateDebounce?.cancel();
    _notificationUpdateDebounce =
        Timer(const Duration(milliseconds: 150), () async {
          try {
            String? imagePath;

            final cachedImagePath = getCachedImagePath(song.id);
            if (cachedImagePath != null && File(cachedImagePath).existsSync()) {
              imagePath = cachedImagePath;
            } else if (song.hasLocalImage &&
                song.localImagePath != null &&
                song.localImagePath!.isNotEmpty) {
              final f = File(song.localImagePath!);
              if (f.existsSync()) imagePath = song.localImagePath!;
            } else if (song.image.isNotEmpty && !_isOfflineMode) {
              unawaited(_downloadAndCacheImage(song));
            }

            final androidDetails = AndroidNotificationDetails(
              'music_channel',
              'Music Controls',
              channelDescription: 'Music playback controls',
              importance: Importance.low,
              priority: Priority.low,
              ongoing: true,
              autoCancel: false,
              showWhen: false,
              largeIcon:
              imagePath != null ? FilePathAndroidBitmap(imagePath) : null,
              category: AndroidNotificationCategory.transport,
              visibility: NotificationVisibility.public,
              enableVibration: false,
              enableLights: false,
              playSound: false,
              actions: _buildNotificationActions(),
            );

            await _notificationsPlugin.show(
              _notificationId,
              song.title,
              song.artist,
              NotificationDetails(android: androidDetails),
            );

            _lastNotificationSongId = song.id;
            _lastNotificationPlayingState = _isPlaying;
          } catch (_) {}
        });
  }

  Future<void> _cancelNotification() async {
    try {
      await _notificationsPlugin.cancel(_notificationId);
    } catch (_) {} finally {
      _lastNotificationSongId = null;
      _lastNotificationPlayingState = false;
    }
  }

  // ============================================================
  // Listeners
  // ============================================================
  void _setupListeners() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _indexSub?.cancel();

    _posSub = _player.positionStream.listen((pos) {
      _position = pos;

      if (_positionNotifyThrottle != null) return;
      _positionNotifyThrottle = Timer(_positionNotifyInterval, () {
        _positionNotifyThrottle = null;
        _scheduleNotify();
      });
    });

    _durSub = _player.durationStream.listen((dur) {
      final d = dur ?? Duration.zero;
      if (d != _duration) {
        _duration = d;
        _scheduleNotify();
      }
    });

    _stateSub = _player.playerStateStream.listen((state) {
      _setPlaying(state.playing);

      final processing = state.processingState;
      _setLoading(processing == ProcessingState.loading ||
          processing == ProcessingState.buffering);

      if (processing == ProcessingState.ready && _isInitialLoad) {
        _setInitialLoad(false);
      }

      if (processing == ProcessingState.completed) {
        if (hasNext) {
          playNext();
        } else {
          _updateNotification();
        }
      }

      _updateNotification();
    });

    _indexSub = _player.currentIndexStream.listen((idx) {
      if (idx == null) return;
      if (_playlist.isEmpty) return;
      if (idx == _currentIndex) return;
      _setCurrentSongByIndex(idx);
    });
  }

  // ============================================================
  // ✅ Headers (cached)
  // ============================================================
  int _fingerprintHeaders(Map<String, String> headers) {
    var h = 17;
    headers.forEach((k, v) {
      h = 37 * h + k.hashCode;
      h = 37 * h + v.hashCode;
    });
    return h;
  }

  Future<Map<String, String>> _getAudioHeadersCached(
      {bool forceRefresh = false}) async {
    final now = DateTime.now();

    final fresh = !forceRefresh &&
        _cachedAudioHeaders != null &&
        _cachedAudioHeadersAt != null &&
        now.difference(_cachedAudioHeadersAt!) < _headersTtl;

    if (fresh) return _cachedAudioHeaders!;

    final headers = await AuthService.getAudioHeaders();
    _cachedAudioHeaders = headers;
    _cachedAudioHeadersAt = now;

    final fp = _fingerprintHeaders(headers);
    if (fp != _headersFingerprint) {
      // headers changed => rebuild net source cache so stale headers aren’t used
      _headersFingerprint = fp;
      _netSourceCache.clear();
      _playlistSource = null;
      _playlistHashKey = 0;
    }

    return headers;
  }

  // ============================================================
  // ✅ Playlist hashing (fast, avoids giant join strings)
  // ============================================================
  int _hashPlaylist(List<Song> list, bool offline) {
    // simple rolling hash of ids, order-sensitive, very fast
    var h = offline ? 0xABCDEF : 0x123456;
    for (final s in list) {
      h = 31 * h + s.id.hashCode;
    }
    h = 31 * h + list.length;
    return h;
  }

  // ============================================================
  // ✅ AudioSource caching (avoids rebuild cost)
  // ============================================================
  AudioSource _getOrCreateNetworkSource(Song song, Map<String, String> headers) {
    final existing = _netSourceCache[song.id];
    if (existing != null) return existing;

    final uri = Uri.parse(song.audioUrl);
    final src = AudioSource.uri(uri, headers: headers, tag: song);
    _netSourceCache[song.id] = src;
    return src;
  }

  AudioSource _getOrCreateLocalSource(Song song) {
    final existing = _localSourceCache[song.id];
    if (existing != null) return existing;

    final path = song.localAudioPath ?? '';
    final normalized =
    path.startsWith('file://') ? Uri.parse(path).toFilePath() : path;

    final src = AudioSource.uri(Uri.file(normalized), tag: song);
    _localSourceCache[song.id] = src;
    return src;
  }

  // ============================================================
  // ✅ Playlist building (FAST start, minimal work)
  // ============================================================
  Future<void> _ensurePlaylistLoaded({required int startIndex}) async {
    if (_playlist.isEmpty) return;

    final hashKey = _hashPlaylist(_playlist, _isOfflineMode);

    // If already loaded for same playlist, just seek (instant)
    if (_playlistSource != null && _playlistHashKey == hashKey) {
      await _player.seek(Duration.zero, index: startIndex);
      return;
    }

    _playlistHashKey = hashKey;

    final headers =
    _isOfflineMode ? <String, String>{} : await _getAudioHeadersCached();

    // Build children using cached AudioSources (very fast)
    final children = <AudioSource>[];
    for (final song in _playlist) {
      if (_isOfflineMode) {
        children.add(_getOrCreateLocalSource(song));
      } else {
        children.add(_getOrCreateNetworkSource(song, headers));
      }
    }

    _playlistSource = ConcatenatingAudioSource(
      useLazyPreparation: true,
      children: children,
    );

    // ✅ preload false => returns quickly
    await _player.setAudioSource(
      _playlistSource!,
      initialIndex: startIndex,
      initialPosition: Duration.zero,
      preload: false,
    );
  }

  // ============================================================
  // Public playback methods (your app expects these)
  // ============================================================
  Future<void> playSong(Song song, {List<Song>? playlist, int? index}) async {
    try {
      _setError(null);
      _setOfflineMode(false);

      if (playlist != null) {
        _playlist = playlist;
        _currentIndex = index ?? _playlist.indexWhere((s) => s.id == song.id);
        if (_currentIndex < 0) _currentIndex = 0;
      } else if (_playlist.isEmpty) {
        _playlist = [song];
        _currentIndex = 0;
      } else {
        final idx = _playlist.indexWhere((s) => s.id == song.id);
        if (idx >= 0) _currentIndex = idx;
      }

      _setInitialLoad(true);

      await _ensurePlaylistLoaded(startIndex: _currentIndex);
      _setCurrentSongByIndex(_currentIndex);

      // ✅ Start immediately
      unawaited(_player.play());

      // never block playback
      unawaited(_checkFavoriteStatus());
      _updateNotification();
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> playPlaylist(List<Song> playlist, {int startIndex = 0}) async {
    if (playlist.isEmpty) return;
    final safeIndex = startIndex.clamp(0, playlist.length - 1);
    await playSong(playlist[safeIndex], playlist: playlist, index: safeIndex);
  }

  Future<void> playDownloadedSong(Song song,
      {List<Song>? playlist, int? index}) async {
    try {
      _setError(null);
      _setOfflineMode(true);

      if (playlist != null) {
        _playlist = playlist;
        _currentIndex = index ?? playlist.indexWhere((s) => s.id == song.id);
        if (_currentIndex < 0) _currentIndex = 0;
      } else {
        _playlist = [song];
        _currentIndex = 0;
      }

      final current = _playlist[_currentIndex];
      final path = current.localAudioPath ?? '';
      if (path.isEmpty) throw Exception('No local audio path found');

      final normalized =
      path.startsWith('file://') ? Uri.parse(path).toFilePath() : path;

      if (!File(normalized).existsSync()) {
        throw Exception('Downloaded file does not exist: $normalized');
      }

      _setInitialLoad(true);

      await _ensurePlaylistLoaded(startIndex: _currentIndex);
      _setCurrentSongByIndex(_currentIndex);

      _isFavorite = false;
      _isFavoriteLoading = false;

      unawaited(_player.play());
      _updateNotification();
      _scheduleNotify();
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> playDownloadedPlaylist(List<Song> playlist,
      {int startIndex = 0}) async {
    if (playlist.isEmpty) return;
    final safeIndex = startIndex.clamp(0, playlist.length - 1);
    await playDownloadedSong(playlist[safeIndex],
        playlist: playlist, index: safeIndex);
  }

  void setDownloadedPlaylist(List<Song> playlist) {
    _playlist = playlist;
    _setOfflineMode(true);
  }

  Future<void> playNext() async {
    if (!hasNext) return;
    final nextIndex = _currentIndex + 1;

    try {
      await _player.seek(Duration.zero, index: nextIndex);
      _setCurrentSongByIndex(nextIndex);
      unawaited(_player.play());
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> playPrevious() async {
    if (!hasPrevious) return;
    final prevIndex = _currentIndex - 1;

    try {
      await _player.seek(Duration.zero, index: prevIndex);
      _setCurrentSongByIndex(prevIndex);
      unawaited(_player.play());
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> play() async {
    try {
      await _player.play();
      _updateNotification();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> pause() async {
    try {
      await _player.pause();
      _updateNotification();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> seek(Duration position) async {
    try {
      await _player.seek(position);
      _position = position;
      _scheduleNotify();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();

      _setPlaying(false);
      _setInitialLoad(false);
      _setLoading(false);
      _setOfflineMode(false);

      _position = Duration.zero;
      _duration = Duration.zero;

      await _cancelNotification();
      _scheduleNotify();
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> cleanupOnLogout() async {
    try {
      await _player.stop();

      _setPlaying(false);
      _setInitialLoad(false);
      _setLoading(false);
      _setOfflineMode(false);

      _position = Duration.zero;
      _duration = Duration.zero;

      _currentSong = null;
      _playlist.clear();
      _currentIndex = -1;

      _isFavorite = false;
      _isFavoriteLoading = false;
      _setError(null);

      _playlistSource = null;
      _playlistHashKey = 0;

      _cachedAudioHeaders = null;
      _cachedAudioHeadersAt = null;
      _headersFingerprint = 0;
      _netSourceCache.clear();
      _localSourceCache.clear();

      _notificationUpdateDebounce?.cancel();
      await _cancelNotification();

      _cachedImages.clear();
      final directory = await getApplicationDocumentsDirectory();
      final imageDir = Directory('${directory.path}/cached_images');
      if (await imageDir.exists()) {
        await imageDir.delete(recursive: true);
      }

      _scheduleNotify();
    } catch (_) {
      await _cancelNotification();
    }
  }

  // ============================================================
  // Status helpers (required by your screens)
  // ============================================================
  bool isSongPlaying(Song song) => _currentSong?.id == song.id && _isPlaying;
  bool isCurrentSong(Song song) => _currentSong?.id == song.id;

  // ============================================================
  // Favorites
  // ============================================================
  Future<void> toggleFavorite() async {
    if (_currentSong == null || _isFavoriteLoading || _isOfflineMode) return;

    _isFavoriteLoading = true;
    _scheduleNotify();

    try {
      final musicId = int.tryParse(_currentSong!.id) ?? 0;

      if (_isFavorite) {
        await _apiService.deleteFavourite(musicId);
      } else {
        await _apiService.addToFavorites(musicId);
      }

      _isFavorite = !_isFavorite;
      _scheduleNotify();

      final context = navigatorKey.currentContext;
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
            Text(_isFavorite ? 'Added to favorites' : 'Removed from favorites'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (_) {
      final context = navigatorKey.currentContext;
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update favorites'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _isFavoriteLoading = false;
      _scheduleNotify();
    }
  }

  Future<void> _checkFavoriteStatus() async {
    if (_currentSong == null || _isOfflineMode) {
      _isFavorite = false;
      _isFavoriteLoading = false;
      _scheduleNotify();
      return;
    }

    _isFavoriteLoading = true;
    _scheduleNotify();

    try {
      final musicId = int.tryParse(_currentSong!.id) ?? 0;
      final response = await _apiService.fetchFavourites();
      _isFavorite = response.favouriteMusic.any((m) => m.musicId == musicId);
    } catch (_) {
      _isFavorite = false;
    } finally {
      _isFavoriteLoading = false;
      _scheduleNotify();
    }
  }

  // ============================================================
  // Error handling
  // ============================================================
  void _handleError(dynamic e) {
    _setPlaying(false);
    _setInitialLoad(false);
    _setLoading(false);
    _setOfflineMode(false);

    _setError(e.toString());
    _cancelNotification();
  }

  // ============================================================
  // Dispose
  // ============================================================
  @override
  void dispose() {
    _positionNotifyThrottle?.cancel();
    _notificationUpdateDebounce?.cancel();

    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _indexSub?.cancel();

    _cancelNotification();
    _player.dispose();

    super.dispose();
  }
}
