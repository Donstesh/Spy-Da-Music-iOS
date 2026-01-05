import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/producer_model.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/models/producer_top_songs_model.dart';
import '../../core/widgets/player/player_controller.dart';
import '../../core/widgets/player/mini_player.dart';
import '../../core/widgets/player/full_screen_player.dart';
import '../../core/models/song_model.dart';

enum SortOption { plays, alphabetical, newest, price, dateAdded }

class ProducerTopSongsScreen extends StatefulWidget {
  final String producerSlug;
  final String producerName;

  const ProducerTopSongsScreen({
    Key? key,
    required this.producerSlug,
    required this.producerName,
  }) : super(key: key);

  @override
  State<ProducerTopSongsScreen> createState() => _ProducerTopSongsScreenState();
}

class _ProducerTopSongsScreenState extends State<ProducerTopSongsScreen> with SingleTickerProviderStateMixin {
  late Future<ProducerTopSongs> _topSongsFuture;
  final ApiService _apiService = ApiService();
  SortOption _sortOption = SortOption.dateAdded;
  bool _isGridView = true;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _topSongsFuture = _fetchTopSongsWithRetry();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<ProducerTopSongs> _fetchTopSongsWithRetry() async {
    try {
      final response = await _apiService.fetchProducerDetail(widget.producerSlug);

      if (response.containsKey('data') && response['data'] != null) {
        return ProducerTopSongs.fromJson(response['data']);
      }

      throw Exception('Invalid response format');
    } catch (e) {
      await Future.delayed(const Duration(seconds: 1));
      return _fetchTopSongsWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _topSongsFuture = _fetchTopSongsWithRetry();
    });
  }

  List<ProducerSong> _sortSongs(List<ProducerSong> songs, SortOption option) {
    final sortedSongs = List<ProducerSong>.from(songs);

    sortedSongs.sort((a, b) {
      switch (option) {
        case SortOption.plays:
          return b.plays.compareTo(a.plays);
        case SortOption.alphabetical:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case SortOption.newest:
          return b.isNewRelease ? 1 : -1;
        case SortOption.price:
          return a.price.compareTo(b.price);
        case SortOption.dateAdded:
          final aDate = a.createdAt ?? '';
          final bDate = b.createdAt ?? '';
          return bDate.compareTo(aDate);
      }
    });

    return sortedSongs;
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  Song _convertToSong(ProducerSong producerSong) {
    return Song(
      id: producerSong.id,
      title: producerSong.title,
      artist: producerSong.artist,
      image: producerSong.image,
      audioUrl: producerSong.audioUrl,
      price: producerSong.price,
      plays: producerSong.plays,
      isExplicit: producerSong.isExplicit,
      isInstrumental: producerSong.isInstrumental,
      isNewRelease: producerSong.isNewRelease,
      producers: [],
      createdAt: producerSong.createdAt,
    );
  }

  void _playSong(BuildContext context, List<ProducerSong> songs, int index) {
    final player = Provider.of<PlayerController>(context, listen: false);
    final song = songs[index];

    // Check if the same song is already playing
    if (player.isSongPlaying(_convertToSong(song))) {
      // Same song is currently playing, just open full screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FullScreenPlayer(),
        ),
      );
    } else if (player.isCurrentSong(_convertToSong(song)) && !player.isPlaying) {
      // Same song is loaded but paused, resume playback and open full screen
      player.play().then((_) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FullScreenPlayer(),
          ),
        );
      });
    } else {
      // Different song or no song playing, play the new song
      final List<Song> playlist = songs.map((producerSong) => _convertToSong(producerSong)).toList();
      player.playPlaylist(playlist, startIndex: index);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FullScreenPlayer(),
        ),
      );
    }
  }

  // Check if a song is currently playing
  bool _isSongPlaying(PlayerController player, ProducerSong song) {
    return player.currentSong?.id == song.id && player.isPlaying;
  }

  // Check if this song is the current song in the player
  bool _isSongLoaded(PlayerController player, ProducerSong song) {
    return player.currentSong?.id == song.id;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Consumer<PlayerController>(
          builder: (context, player, child) {
            return Column(
              children: [
                // Custom AppBar - MATCHING REFERENCE SCREEN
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
                          '${widget.producerName} - Top Songs',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // Sort dropdown
                      PopupMenuButton<SortOption>(
                        icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                        onSelected: (SortOption option) {
                          setState(() {
                            _sortOption = option;
                          });
                        },
                        itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
                          PopupMenuItem<SortOption>(
                            value: SortOption.plays,
                            child: Text('Sort by plays', style: TextStyle(fontSize: 14.sp)),
                          ),
                          PopupMenuItem<SortOption>(
                            value: SortOption.alphabetical,
                            child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp)),
                          ),
                          PopupMenuItem<SortOption>(
                            value: SortOption.newest,
                            child: Text('Newest First', style: TextStyle(fontSize: 14.sp)),
                          ),
                          PopupMenuItem<SortOption>(
                            value: SortOption.price,
                            child: Text('Price (Low to High)', style: TextStyle(fontSize: 14.sp)),
                          ),
                          PopupMenuItem<SortOption>(
                            value: SortOption.dateAdded,
                            child: Text('Date Added', style: TextStyle(fontSize: 14.sp)),
                          ),
                        ],
                      ),
                      SizedBox(width: 8.w),

                      // View toggle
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
                        icon: Icon(Icons.refresh, color: Colors.white, size: 20.w),
                        onPressed: _refreshData,
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshData,
                    color: Colors.red,
                    backgroundColor: Colors.black,
                    child: FutureBuilder<ProducerTopSongs>(
                      future: _topSongsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return _buildLoadingScreen();
                        }

                        if (snapshot.hasError) {
                          return _buildErrorState(snapshot.error!);
                        }

                        if (!snapshot.hasData || snapshot.data!.songs.isEmpty) {
                          return _buildEmptyState();
                        }

                        final data = snapshot.data!;
                        final sortedSongs = _sortSongs(data.songs, _sortOption);

                        return _isGridView
                            ? _buildSongsGrid(sortedSongs, context)
                            : _buildSongsList(sortedSongs, context);
                      },
                    ),
                  ),
                ),

                // Mini Player - ADDED BACK
                const MiniPlayer(),
              ],
            );
          },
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
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                strokeWidth: 3.0,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Loading Top Songs...',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 16.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongsGrid(List<ProducerSong> songs, BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isLandscape = screenWidth > constraints.maxHeight;
        final isTablet = screenWidth > 600;

        // Dynamic grid calculation based on screen size - MATCHING REFERENCE
        int crossAxisCount;
        if (isTablet) {
          crossAxisCount = isLandscape ? 6 : 5; // Tablet: 5 portrait, 6 landscape
        } else {
          crossAxisCount = isLandscape ? 4 : 3; // Mobile: 3 portrait, 4 landscape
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
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: itemWidth / itemHeight,
            ),
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              return _buildSongGridItem(song, index, songs, context, isTablet);
            },
          ),
        );
      },
    );
  }

  Widget _buildSongGridItem(ProducerSong song, int index, List<ProducerSong> songs, BuildContext context, bool isTablet) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    final isPlaying = _isSongPlaying(playerController, song);
    final isLoaded = _isSongLoaded(playerController, song);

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
              child: CachedNetworkImage(
                imageUrl: song.image,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.music_note,
                      color: Colors.grey[600],
                      size: isTablet ? 40.w : 32.w,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.error,
                      color: Colors.grey[600],
                      size: isTablet ? 40.w : 32.w,
                    ),
                  ),
                ),
              ),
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
                    // Top row with price and ALL badges together - MATCHING REFERENCE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Price badge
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
                        ),

                        // ALL badges in a row at the top right - N, I, E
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

                    // Bottom content area - Title and Artist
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

                        // Artist name
                        Text(
                          song.artist,
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: isTablet ? 12.sp : 10.sp,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
                    _playSong(context, songs, index);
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

  Widget _buildSongsList(List<ProducerSong> songs, BuildContext context) {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final song = songs[index];
          return _buildSongListItem(song, index, songs, context);
        },
      ),
    );
  }

  Widget _buildSongListItem(ProducerSong song, int index, List<ProducerSong> songs, BuildContext context) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    final isPlaying = _isSongPlaying(playerController, song);
    final isLoaded = _isSongLoaded(playerController, song);

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      height: 140.h, // Fixed height for list items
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
            // Background Image - Covers entire container
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: song.image,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.music_note,
                      color: Colors.grey[600],
                      size: 40.w,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.error,
                      color: Colors.grey[600],
                      size: 40.w,
                    ),
                  ),
                ),
              ),
            ),

            // Dark overlay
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
                    stops: [0.0, 0.4, 0.7, 1.0],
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
                      size: 30.w,
                    ),
                  ),
                ),
              ),

            // Loaded overlay
            if (isLoaded && !isPlaying)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.4),
                  child: Center(
                    child: Icon(
                      Icons.music_note,
                      color: Colors.white,
                      size: 40.w,
                    ),
                  ),
                ),
              ),

            // Content
            Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Title with playing indicator
                        Row(
                          children: [
                            if (isPlaying)
                              Icon(
                                Icons.play_arrow,
                                color: Colors.red,
                                size: 16.w,
                              ),
                            if (isLoaded && !isPlaying)
                              Icon(
                                Icons.music_note,
                                color: Colors.white,
                                size: 16.w,
                              ),
                            if (isPlaying || (isLoaded && !isPlaying))
                              SizedBox(width: 6.w),
                            Expanded(
                              child: Text(
                                song.title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),

                        // Artist
                        Text(
                          song.artist,
                          style: TextStyle(
                            color: Colors.grey[300],
                            fontSize: 14.sp,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 8.h),

                        // Info row - Plays and Price
                        Row(
                          children: [
                            Icon(Icons.play_arrow, size: 14.w, color: Colors.lightGreenAccent),
                            SizedBox(width: 4.w),
                            Text(
                              '${song.plays} plays',
                              style: TextStyle(color: Colors.lightGreenAccent, fontSize: 12.sp),
                            ),
                            SizedBox(width: 16.w),
                            Text(
                              '£${song.price.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Right side - ALL badges in a column
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // ALL badges in a column - N, I, E
                      Column(
                        children: [
                          // New release badge - N
                          if (song.isNewRelease)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                              margin: EdgeInsets.only(bottom: 4.h),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.green.shade600, Colors.green.shade400],
                                ),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                'N',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          // Instrumental badge - I
                          if (song.isInstrumental)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                              margin: EdgeInsets.only(bottom: 4.h),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.purple.shade600, Colors.purpleAccent],
                                ),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                'I',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          // Explicit badge - E
                          if (song.isExplicit)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                              decoration: BoxDecoration(
                                color: Colors.red,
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
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Tap overlay
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    _playSong(context, songs, index);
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
                'Failed to Load Top Songs',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Please check your internet connection and try again.',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 14.sp,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30.r),
                  ),
                ),
                onPressed: _refreshData,
                child: Text(
                  'Retry',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
                'No Top Songs Available',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for new songs!',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 14.sp,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[700],
                  padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30.r),
                  ),
                ),
                onPressed: _refreshData,
                child: Text(
                  'Refresh',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Animated Waveform Widget - FROM REFERENCE SCREEN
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