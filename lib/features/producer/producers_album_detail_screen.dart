// lib/features/producers/producers_album_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/models/album_model.dart';
import '../../core/models/song_model.dart';
import '../../core/widgets/player/full_screen_player.dart';
import '../../core/widgets/player/player_controller.dart';
import '../../core/widgets/player/mini_player.dart';
import '../../services/api_service.dart';

enum SortOption { alphabetical, dateAdded, trackNumber }

class ProducersAlbumScreen extends StatefulWidget {
  final String albumSlug;

  const ProducersAlbumScreen({Key? key, required this.albumSlug}) : super(key: key);

  @override
  State<ProducersAlbumScreen> createState() => _ProducersAlbumScreenState();
}

class _ProducersAlbumScreenState extends State<ProducersAlbumScreen> with SingleTickerProviderStateMixin {
  late Future<Album> _albumFuture;
  SortOption _sortOption = SortOption.trackNumber;
  bool _isGridView = true;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _albumFuture = _fetchAlbumWithRetry();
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

  Future<Album> _fetchAlbumWithRetry() async {
    try {
      Album album = await ApiService().fetchAlbumDetail(widget.albumSlug);
      return album;
    } catch (e) {
      await Future.delayed(const Duration(seconds: 1));
      return _fetchAlbumWithRetry();
    }
  }

  List<Song> _sortSongs(List<Song> songs) {
    final sortedSongs = List<Song>.from(songs);

    switch (_sortOption) {
      case SortOption.alphabetical:
        sortedSongs.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case SortOption.dateAdded:
        sortedSongs.sort((a, b) {
          if (a.createdAt != null && b.createdAt != null) {
            return b.createdAt!.compareTo(a.createdAt!);
          }
          return b.id.compareTo(a.id);
        });
        break;
      case SortOption.trackNumber:
        sortedSongs.sort((a, b) => a.id.compareTo(b.id));
        break;
    }

    return sortedSongs;
  }

  Future<void> _refreshData() async {
    setState(() {
      _albumFuture = _fetchAlbumWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  void _playSong(BuildContext context, List<Song> playlist, int index) {
    final player = Provider.of<PlayerController>(context, listen: false);
    final song = playlist[index];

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

  bool _isSongPlaying(PlayerController player, Song song) {
    return player.currentSong?.id == song.id && player.isPlaying;
  }

  bool _isSongLoaded(PlayerController player, Song song) {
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

                      // Album title
                      Expanded(
                        child: FutureBuilder<Album>(
                          future: _albumFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return Text(
                                'Loading...',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              );
                            }

                            if (snapshot.hasData) {
                              return Text(
                                snapshot.data!.name,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              );
                            }

                            return Text(
                              'Album',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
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
                            value: SortOption.trackNumber,
                            child: Text('Track Number', style: TextStyle(fontSize: 14.sp)),
                          ),
                          PopupMenuItem<SortOption>(
                            value: SortOption.alphabetical,
                            child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp)),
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
                    child: FutureBuilder<Album>(
                      future: _albumFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return _buildLoadingScreen();
                        }

                        if (snapshot.hasError) {
                          return _buildErrorState(snapshot.error!);
                        }

                        if (!snapshot.hasData) {
                          return _buildEmptyState();
                        }

                        final album = snapshot.data!;
                        final songs = _sortSongs(album.songs);

                        return _isGridView
                            ? _buildAlbumWithGrid(album, songs, context)
                            : _buildAlbumWithList(album, songs, context);
                      },
                    ),
                  ),
                ),

                // Mini Player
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
              'Loading Album...',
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

  Widget _buildAlbumWithGrid(Album album, List<Song> songs, BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Album header
        SliverToBoxAdapter(
          child: Column(
            children: [
              // Album image
              Container(
                margin: EdgeInsets.all(16.w),
                width: 250.w,
                height: 250.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 8.r,
                      spreadRadius: 2.r,
                      offset: Offset(0, 4.h),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: CachedNetworkImage(
                    imageUrl: album.image,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: Colors.grey[800],
                      child: Center(
                        child: Icon(
                          Icons.album,
                          color: Colors.grey[600],
                          size: 60.w,
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[800],
                      child: Center(
                        child: Icon(
                          Icons.error,
                          color: Colors.grey[600],
                          size: 60.w,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Album info
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      album.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 12.h),

                    // Album metadata
                    if (album.copyright != null || album.publisher != null)
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (album.copyright != null)
                              Text(
                                '© ${album.copyright!}',
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 13.sp,
                                ),
                              ),
                            if (album.publisher != null)
                              Text(
                                'Published by ${album.publisher!}',
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 13.sp,
                                ),
                              ),
                          ],
                        ),
                      ),
                    SizedBox(height: 20.h),

                    // Tracks header
                    if (songs.isNotEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Tracks (${songs.length})',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _getSortOptionText(),
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    SizedBox(height: 16.h),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Songs grid
        if (songs.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12.w,
                mainAxisSpacing: 12.h,
                childAspectRatio: 0.75,
              ),
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final song = songs[index];
                  return _buildSongGridItem(song, index, songs, context);
                },
                childCount: songs.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSongGridItem(Song song, int index, List<Song> songs, BuildContext context) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    final isPlaying = _isSongPlaying(playerController, song);
    final isLoaded = _isSongLoaded(playerController, song);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14.r),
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
        borderRadius: BorderRadius.circular(14.r),
        child: Stack(
          children: [
            // Background Image
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: song.image,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.music_note,
                      color: Colors.grey[600],
                      size: 32.w,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.error,
                      color: Colors.grey[600],
                      size: 32.w,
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
                      size: 40.w,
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

            // Content on top of image
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top row with track number and badges
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Track number
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        // Badges
                        Row(
                          children: [
                            // New release badge - N
                            if (song.isNewRelease)
                              Container(
                                margin: EdgeInsets.only(left: 4.w),
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 5.h),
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
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            // Instrumental badge - I
                            if (song.isInstrumental)
                              Container(
                                margin: EdgeInsets.only(left: 4.w),
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 5.h),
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
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            // Explicit badge - E
                            if (song.isExplicit)
                              Container(
                                margin: EdgeInsets.only(left: 4.w),
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 5.h),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Text(
                                  'E',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),

                    // Bottom content - Title only (price removed)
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
                                size: 14.w,
                              ),
                            if (isLoaded && !isPlaying)
                              Icon(
                                Icons.music_note,
                                color: Colors.white,
                                size: 14.w,
                              ),
                            if (isPlaying || (isLoaded && !isPlaying))
                              SizedBox(width: 6.w),
                            Expanded(
                              child: Text(
                                song.title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        // REMOVED: Price text at bottom
                        // SizedBox(height: 6.h),
                        // Text(
                        //   '£${song.price.toStringAsFixed(2)}',
                        //   style: TextStyle(
                        //     color: Colors.grey[300],
                        //     fontSize: 12.sp,
                        //     fontWeight: FontWeight.w600,
                        //   ),
                        // ),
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

  Widget _buildAlbumWithList(Album album, List<Song> songs, BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Album header for list view
        SliverToBoxAdapter(
          child: Column(
            children: [
              // Album image
              Container(
                margin: EdgeInsets.all(16.w),
                width: 200.w,
                height: 200.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.r),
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
                  borderRadius: BorderRadius.circular(12.r),
                  child: CachedNetworkImage(
                    imageUrl: album.image,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: Colors.grey[800],
                      child: Center(
                        child: Icon(
                          Icons.album,
                          color: Colors.grey[600],
                          size: 50.w,
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[800],
                      child: Center(
                        child: Icon(
                          Icons.error,
                          color: Colors.grey[600],
                          size: 50.w,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Album info
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      album.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 12.h),

                    // Album metadata
                    if (album.copyright != null || album.publisher != null)
                      Container(
                        padding: EdgeInsets.all(12.w),
                        margin: EdgeInsets.only(bottom: 12.h),
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (album.copyright != null)
                              Text(
                                '© ${album.copyright!}',
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 13.sp,
                                ),
                              ),
                            if (album.publisher != null)
                              Text(
                                'Published by ${album.publisher!}',
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 13.sp,
                                ),
                              ),
                          ],
                        ),
                      ),

                    // Tracks header
                    if (songs.isNotEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Tracks (${songs.length})',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _getSortOptionText(),
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    SizedBox(height: 16.h),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Songs list
        if (songs.isNotEmpty)
          SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) {
                final song = songs[index];
                return _buildSongListItem(song, index, songs, context);
              },
              childCount: songs.length,
            ),
          ),
      ],
    );
  }

  Widget _buildSongListItem(Song song, int index, List<Song> songs, BuildContext context) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    final isPlaying = _isSongPlaying(playerController, song);
    final isLoaded = _isSongLoaded(playerController, song);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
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
            // Background Image
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: song.image,
                fit: BoxFit.cover,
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
                        // Track number and title
                        Row(
                          children: [
                            Container(
                              width: 30.w,
                              alignment: Alignment.center,
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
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
                                  // REMOVED: Price text
                                  // SizedBox(height: 8.h),
                                  // Text(
                                  //   '£${song.price.toStringAsFixed(2)}',
                                  //   style: TextStyle(
                                  //     color: Colors.grey[300],
                                  //     fontSize: 14.sp,
                                  //   ),
                                  // ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Right side - Badges
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        children: [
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
                          if (song.isExplicit)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(8.r),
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

  String _getSortOptionText() {
    switch (_sortOption) {
      case SortOption.alphabetical:
        return 'A-Z';
      case SortOption.dateAdded:
        return 'Date Added';
      case SortOption.trackNumber:
        return 'Track Number';
    }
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
                'Failed to Load Album',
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
              Icon(Icons.album, size: 80.w, color: Colors.grey[700]),
              SizedBox(height: 24.h),
              Text(
                'No Album Available',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for album details!',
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

// Animated Waveform Widget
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