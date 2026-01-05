import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:spyda_music/features/screens/song_details_screen.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/core/widgets/player/player_controller.dart';
import 'package:spyda_music/core/widgets/player/full_screen_player.dart';
import 'package:spyda_music/core/models/song_model.dart';
import '../../core/models/singles_model.dart';
import '../../services/api_service.dart';

enum SongSortOption { alphabetical, dateAdded, price }

class SongsScreen extends StatefulWidget {
  const SongsScreen({Key? key}) : super(key: key);

  @override
  State<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends State<SongsScreen> with RouteAware {
  late Future<List<SinglesModel>> _songsFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true;
  SongSortOption _sortOption = SongSortOption.dateAdded;

  // ✅ Prevent pushing FullScreenPlayer twice
  bool _isOpeningPlayer = false;

  @override
  void initState() {
    super.initState();
    _songsFuture = _fetchSongsWithRetry();
  }

  @override
  void didPopNext() {
    _refreshData();
    super.didPopNext();
  }

  Future<List<SinglesModel>> _fetchSongsWithRetry() async {
    try {
      List<SinglesModel> songs = await _apiService.fetchSongs();
      songs = _sortSongs(songs, _sortOption);
      return songs;
    } catch (e) {
      await Future.delayed(const Duration(seconds: 1));
      return _fetchSongsWithRetry();
    }
  }

  List<SinglesModel> _sortSongs(List<SinglesModel> songs, SongSortOption option) {
    final sortedSongs = List<SinglesModel>.from(songs);

    sortedSongs.sort((a, b) {
      switch (option) {
        case SongSortOption.alphabetical:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case SongSortOption.dateAdded:
          final aDate = a.createdAt;
          final bDate = b.createdAt;
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        case SongSortOption.price:
          return a.price.compareTo(b.price);
      }
    });

    return sortedSongs;
  }

  Future<void> _refreshData() async {
    setState(() {
      _songsFuture = _fetchSongsWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  // Convert SinglesModel -> Song (for PlayerController)
  Song _toSong(SinglesModel song) {
    return Song(
      id: song.id,
      title: song.title,
      artist: song.artist ?? 'Unknown Artist',
      album: null,
      image: song.image,
      price: song.price,
      plays: song.plays ?? 0,
      isExplicit: song.isExplicit == true,
      isInstrumental: song.isInstrumental == true,
      isNewRelease: song.isNewRelease == true,
      producers: song.producers ?? [],
      category: null,
      isrcCode: null,
      copyright: null,
      publisher: null,
      createdAt: song.createdAt?.toIso8601String(),
      audioUrl: song.audioUrl,
    );
  }

  // ✅ Push FullScreenPlayer ONCE (IMPORTANT: DO NOT await)
  void _pushFullPlayerOnce(BuildContext context) {
    if (_isOpeningPlayer) return;
    if (!mounted) return;

    // If we are already on FullScreenPlayer, don't push again.
    final currentName = ModalRoute.of(context)?.settings.name;
    if (currentName == '/FullScreenPlayer') return;

    _isOpeningPlayer = true;

    Navigator.of(context)
        .push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/FullScreenPlayer'),
        builder: (_) => const FullScreenPlayer(),
      ),
    )
        .whenComplete(() {
      // When player closes, allow opening again
      _isOpeningPlayer = false;
    });
  }

  // ✅ EXACT Producers workflow:
  // 1) Push full player (no await)
  // 2) Start playback
  Future<void> _playAndOpenPlayer(BuildContext context, SinglesModel song) async {
    final playerController = context.read<PlayerController>();
    final songToPlay = _toSong(song);

    // ✅ 1) OPEN player immediately
    _pushFullPlayerOnce(context);

    // If audio url missing, keep player open but notify
    if (song.audioUrl.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to play song: Audio URL is missing'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // ✅ 2) If already current song: just ensure it plays
    if (playerController.currentSong?.id == song.id) {
      if (!playerController.isPlaying) {
        try {
          await playerController.play();
        } catch (_) {}
      }
      return;
    }

    // ✅ 3) Otherwise start the new song
    try {
      await playerController.playSong(songToPlay);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error playing song: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // EQ icon tap: just open player (no await)
  void _openEQPlayer(BuildContext context) {
    _pushFullPlayerOnce(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PopupMenuButton<SongSortOption>(
                    icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                    onSelected: (SongSortOption option) {
                      setState(() {
                        _sortOption = option;
                        _songsFuture = _fetchSongsWithRetry();
                      });
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<SongSortOption>>[
                      PopupMenuItem(
                        value: SongSortOption.dateAdded,
                        child: Text('Newest First', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem(
                        value: SongSortOption.alphabetical,
                        child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem(
                        value: SongSortOption.price,
                        child: Text('Price (Low to High)', style: TextStyle(fontSize: 14.sp)),
                      ),
                    ],
                  ),
                  SizedBox(width: 8.w),
                  IconButton(
                    icon: Icon(_isGridView ? Icons.list : Icons.grid_view, color: Colors.white, size: 20.w),
                    onPressed: _toggleView,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  SizedBox(width: 8.w),
                  IconButton(
                    icon: Icon(Icons.refresh, color: Colors.white, size: 20.w),
                    onPressed: _refreshData,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshData,
                color: Colors.red,
                backgroundColor: Colors.black,
                child: FutureBuilder<List<SinglesModel>>(
                  future: _songsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingScreen();
                    }

                    if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error!);
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return _buildEmptyState();
                    }

                    return _isGridView ? _buildSongGrid(snapshot.data!) : _buildSongList(snapshot.data!);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 60.w,
              height: 60.w,
              child: const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                strokeWidth: 3.0,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Loading Songs...',
              style: TextStyle(color: Colors.grey[400], fontSize: 16.sp, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongGrid(List<SinglesModel> songs) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isLandscape = screenWidth > constraints.maxHeight;
        final isTablet = screenWidth > 600;

        int crossAxisCount;
        if (isTablet) {
          crossAxisCount = isLandscape ? 6 : 5;
        } else {
          crossAxisCount = isLandscape ? 4 : 3;
        }

        final spacing = isTablet ? 16.w : 12.w;
        final padding = isTablet ? 16.w : 12.w;
        final availableWidth = screenWidth - (2 * padding) - (spacing * (crossAxisCount - 1));
        final itemWidth = availableWidth / crossAxisCount;
        final itemHeight = itemWidth * 1.3;

        return Container(
          color: Colors.black,
          padding: EdgeInsets.all(padding),
          child: GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: itemWidth / itemHeight,
            ),
            itemCount: songs.length,
            itemBuilder: (context, index) => _buildSongCard(songs[index], isTablet),
          ),
        );
      },
    );
  }

  // ✅ reactive + EQ overlay + guarded navigation
  Widget _buildSongCard(SinglesModel song, bool isTablet) {
    return Consumer<PlayerController>(
      builder: (context, player, _) {
        final isPlaying = player.currentSong?.id == song.id && player.isPlaying;
        final isLoaded = player.currentSong?.id == song.id;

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
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: song.image,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: Colors.grey[800],
                      child: Center(
                        child: Icon(Icons.music_note, color: Colors.grey[600], size: isTablet ? 40.w : 32.w),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[800],
                      child: Center(
                        child: Icon(Icons.error, color: Colors.grey[600], size: isTablet ? 40.w : 32.w),
                      ),
                    ),
                  ),
                ),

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
                        stops: const [0.0, 0.3, 0.6, 0.8, 1.0],
                      ),
                    ),
                  ),
                ),

                // ✅ EQ icon (ONLY when loaded; tap opens Full Player)
                if (isLoaded)
                  Positioned(
                    top: isTablet ? 10.w : 8.w,
                    right: isTablet ? 10.w : 8.w,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _openEQPlayer(context),
                      child: Container(
                        padding: EdgeInsets.all(isTablet ? 8.w : 7.w),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.65),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isPlaying ? Colors.red : Colors.white.withOpacity(0.45),
                            width: 1.2,
                          ),
                        ),
                        child: Icon(
                          Icons.equalizer,
                          color: isPlaying ? Colors.red : Colors.white,
                          size: isTablet ? 18.w : 16.w,
                        ),
                      ),
                    ),
                  ),

                if (isPlaying)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withOpacity(0.55),
                      child: Center(child: AnimatedWaveform(color: Colors.red, size: isTablet ? 50.w : 40.w)),
                    ),
                  ),

                if (isLoaded && !isPlaying)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withOpacity(0.25),
                      child: Center(
                        child: Icon(Icons.music_note, color: Colors.white, size: isTablet ? 50.w : 40.w),
                      ),
                    ),
                  ),

                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.all(isTablet ? 14.w : 12.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          song.title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isTablet ? 15.sp : 13.sp,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 6.h),
                        if (song.artist != null && song.artist!.isNotEmpty)
                          Text(
                            song.artist!,
                            style: TextStyle(color: Colors.grey[300], fontSize: isTablet ? 12.sp : 11.sp),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ),

                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _playAndOpenPlayer(context, song),
                      onLongPress: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => SongDetailScreen(songId: int.parse(song.id))),
                        ).then((_) => _refreshData());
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
      },
    );
  }

  Widget _buildSongList(List<SinglesModel> songs) {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, index) => _buildSongListItem(songs[index]),
      ),
    );
  }

  Widget _buildSongListItem(SinglesModel song) {
    return Consumer<PlayerController>(
      builder: (context, player, _) {
        final isPlaying = player.currentSong?.id == song.id && player.isPlaying;
        final isLoaded = player.currentSong?.id == song.id;

        return Container(
          margin: EdgeInsets.symmetric(vertical: 8.h),
          height: 140.h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 6.r,
                spreadRadius: 1.r,
                offset: Offset(0, 3.h),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.r),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: song.image,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: Colors.grey[800],
                      child: Center(child: Icon(Icons.music_note, color: Colors.grey[600], size: 40.w)),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[800],
                      child: Center(child: Icon(Icons.error, color: Colors.grey[600], size: 40.w)),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.black.withOpacity(0.9),
                          Colors.black.withOpacity(0.7),
                          Colors.black.withOpacity(0.5),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.4, 0.7, 1.0],
                      ),
                    ),
                  ),
                ),

                if (isLoaded)
                  Positioned(
                    top: 10.h,
                    right: 10.w,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _openEQPlayer(context),
                      child: Container(
                        padding: EdgeInsets.all(7.w),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.65),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isPlaying ? Colors.red : Colors.white.withOpacity(0.45),
                            width: 1.2,
                          ),
                        ),
                        child: Icon(Icons.equalizer, color: isPlaying ? Colors.red : Colors.white, size: 16.w),
                      ),
                    ),
                  ),

                if (isPlaying)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withOpacity(0.55),
                      child: Center(child: AnimatedWaveform(color: Colors.red, size: 30.w)),
                    ),
                  ),

                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              song.title,
                              style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 8.h),
                            if (song.artist != null && song.artist!.isNotEmpty)
                              Text(
                                song.artist!,
                                style: TextStyle(color: Colors.grey[300], fontSize: 12.sp),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _playAndOpenPlayer(context, song),
                      onLongPress: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => SongDetailScreen(songId: int.parse(song.id))),
                        ).then((_) => _refreshData());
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
      },
    );
  }

  Widget _buildErrorState(dynamic error) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 80.w, color: Colors.grey[700]),
              SizedBox(height: 24.h),
              Text(
                'Failed to Load Songs',
                style: TextStyle(color: Colors.white, fontSize: 20.sp, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Please check your internet connection and try again.',
                style: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
                ),
                onPressed: _refreshData,
                child: Text('Retry', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.music_off, size: 80.w, color: Colors.grey[700]),
              SizedBox(height: 24.h),
              Text(
                'No Songs Available',
                style: TextStyle(color: Colors.white, fontSize: 20.sp, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for new music!',
                style: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[700],
                  padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
                ),
                onPressed: _refreshData,
                child: Text('Refresh', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ✅ Animated Waveform Widget
class AnimatedWaveform extends StatefulWidget {
  final Color color;
  final double size;

  const AnimatedWaveform({Key? key, required this.color, required this.size}) : super(key: key);

  @override
  State<AnimatedWaveform> createState() => _AnimatedWaveformState();
}

class _AnimatedWaveformState extends State<AnimatedWaveform> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 800), vsync: this)
      ..repeat(reverse: true);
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
          painter: WaveformPainter(animationValue: _animation.value, color: widget.color),
        );
      },
    );
  }
}

class WaveformPainter extends CustomPainter {
  final double animationValue;
  final Color color;

  WaveformPainter({required this.animationValue, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..strokeWidth = 2.0;

    final centerY = size.height / 2;
    final barWidth = size.width / 12;
    final maxBarHeight = size.height * 0.8;

    for (int i = 0; i < 5; i++) {
      final x = barWidth * 2 + i * barWidth * 2;
      final barHeight = maxBarHeight * _getBarHeight(i, animationValue);
      final top = centerY - barHeight / 2;
      final bottom = centerY + barHeight / 2;

      canvas.drawRect(Rect.fromPoints(Offset(x, top), Offset(x + barWidth, bottom)), paint);
    }
  }

  double _getBarHeight(int index, double animationValue) {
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
    return oldDelegate.animationValue != animationValue || oldDelegate.color != color;
  }
}