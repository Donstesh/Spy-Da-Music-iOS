import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/core/models/playlist_model.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/core/widgets/player/full_screen_player.dart';
import 'package:spyda_music/core/widgets/player/player_controller.dart';
import 'package:spyda_music/core/widgets/player/mini_player.dart';
import 'package:spyda_music/services/api_service.dart';

enum SortOption { plays, alphabetical, newest, price, dateAdded }

class PlaylistDetailScreen extends StatefulWidget {
  final String playlistId;

  const PlaylistDetailScreen({Key? key, required this.playlistId}) : super(key: key);

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> with SingleTickerProviderStateMixin {
  late Future<PlaylistDetail> _playlistFuture;
  final ApiService _apiService = ApiService();
  late AnimationController _animationController;
  SortOption _sortOption = SortOption.newest;
  bool _isGridView = true;
  bool _isDescriptionExpanded = false;

  @override
  void initState() {
    super.initState();
    _playlistFuture = _fetchPlaylistWithRetry();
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

  Future<PlaylistDetail> _fetchPlaylistWithRetry() async {
    try {
      return await _apiService.fetchPlaylistDetail(widget.playlistId);
    } catch (e) {
      debugPrint('Error in _fetchPlaylistWithRetry: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchPlaylistWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _playlistFuture = _fetchPlaylistWithRetry();
    });
  }

  Future<void> _addSongToPlaylist(String musicId) async {
    try {
      await _apiService.addSongToPlaylist(
        playlistId: widget.playlistId,
        musicId: musicId,
      );
      _refreshData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Song added to playlist'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add song: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _removeSongFromPlaylist(String musicId) async {
    try {
      await _apiService.removeSongFromPlaylist(
        playlistId: widget.playlistId,
        musicId: musicId,
      );
      _refreshData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Song removed from playlist'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove song: $e'),
          backgroundColor: Colors.red,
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

  List<Song> _sortSongs(List<Song> songs, SortOption option) {
    final sortedSongs = List<Song>.from(songs);

    sortedSongs.sort((a, b) {
      switch (option) {
        case SortOption.plays:
          return b.plays.compareTo(a.plays);
        case SortOption.alphabetical:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case SortOption.newest:
          if (a.isNewRelease && b.isNewRelease) {
            return a.title.toLowerCase().compareTo(b.title.toLowerCase());
          }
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
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white, size: 20.w),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                  SizedBox(width: 8.w),

                  Expanded(
                    child: FutureBuilder<PlaylistDetail>(
                      future: _playlistFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Text(
                            'Loading...',
                            style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                          );
                        }

                        if (snapshot.hasData) {
                          return Text(
                            snapshot.data!.name,
                            style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          );
                        }

                        return Text(
                          'Playlist',
                          style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),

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
                child: FutureBuilder<PlaylistDetail>(
                  future: _playlistFuture,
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

                    final playlist = snapshot.data!;
                    final songs = playlist.songs;
                    final sortedSongs = _sortSongs(songs, _sortOption);

                    return Column(
                      children: [
                        _buildPlaylistInfoSection(playlist),
                        SizedBox(height: 8.h),

                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'All Songs (${sortedSongs.length})',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 8.h),

                        Expanded(
                          child: _isGridView
                              ? _buildSongsGrid(sortedSongs, context)
                              : _buildSongsList(sortedSongs, context),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistInfoSection(PlaylistDetail playlist) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            playlist.name,
            style: TextStyle(
              color: Colors.white,
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4.h),

          if (playlist.createdBy != null && playlist.createdBy!.isNotEmpty)
            Text(
              'Created by: ${playlist.createdBy!}',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 16.sp,
              ),
              textAlign: TextAlign.center,
            ),
          SizedBox(height: 12.h),

          if (playlist.description != null && playlist.description!.isNotEmpty)
            _buildDescriptionSection(playlist.description!),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(String description) {
    final plainText = description.trim();
    if (plainText.isEmpty) return SizedBox();

    final textSpan = TextSpan(
      text: plainText,
      style: TextStyle(
        color: Colors.grey[300],
        fontSize: 14.sp,
        height: 1.5,
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      maxLines: 3,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: MediaQuery.of(context).size.width - 32.w);

    final needsExpansion = textPainter.didExceedMaxLines;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Playlist Description',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8.h),

          Text(
            plainText,
            style: TextStyle(
              color: Colors.grey[300],
              fontSize: 14.sp,
              height: 1.5,
            ),
            textAlign: TextAlign.justify,
            maxLines: _isDescriptionExpanded ? null : 3,
            overflow: _isDescriptionExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
          ),

          if (needsExpansion)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _isDescriptionExpanded = !_isDescriptionExpanded;
                  });
                },
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size(50.w, 30.h),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _isDescriptionExpanded ? 'Read Less' : 'Read More',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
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
              'Loading Playlist...',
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

  Widget _buildSongsGrid(List<Song> songs, BuildContext context) {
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
            itemBuilder: (context, index) {
              final song = songs[index];
              return _buildSongGridItem(song, index, songs, context, isTablet);
            },
          ),
        );
      },
    );
  }

  Widget _buildSongGridItem(Song song, int index, List<Song> songs, BuildContext context, bool isTablet) {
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

            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(isTablet ? 14.w : 12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 10.w : 8.w,
                            vertical: isTablet ? 6.h : 5.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Icon(
                            Icons.remove,
                            color: Colors.white,
                            size: isTablet ? 14.w : 12.w,
                          ),
                        ),
                      ],
                    ),

                    Align(
                      alignment: Alignment.topRight,
                      child: Wrap(
                        spacing: 4.w,
                        runSpacing: 4.h,
                        children: [
                          if (song.isNewRelease)
                            Container(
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
                          if (song.isInstrumental)
                            Container(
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
                          if (song.isExplicit)
                            Container(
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
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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

                        Text(
                          song.artist,
                          style: TextStyle(
                            color: Colors.grey[300],
                            fontSize: isTablet ? 12.sp : 11.sp,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: isTablet ? 6.h : 4.h),

                        if (song.album != null && song.album!.isNotEmpty)
                          Text(
                            'Album: ${song.album!}',
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: isTablet ? 11.sp : 10.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        SizedBox(height: isTablet ? 4.h : 2.h),

                        if (song.category != null && song.category!.isNotEmpty)
                          Text(
                            'Genre: ${song.category!}',
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: isTablet ? 11.sp : 10.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),

                        if (song.producers.isNotEmpty)
                          Text(
                            'Prod: ${song.producers.join(", ")}',
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: isTablet ? 10.sp : 9.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),

                        SizedBox(height: isTablet ? 8.h : 6.h),
                        Row(
                          children: [
                            Icon(Icons.play_arrow, size: isTablet ? 12.w : 10.w, color: Colors.lightGreenAccent),
                            SizedBox(width: 4.w),
                            Text(
                              '${song.plays}',
                              style: TextStyle(
                                color: Colors.lightGreenAccent,
                                fontSize: isTablet ? 12.sp : 10.sp,
                              ),
                            ),
                            Spacer(),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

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

            Positioned(
              top: 8.w,
              right: 8.w,
              child: GestureDetector(
                onTap: () => _removeSongFromPlaylist(song.id),
                child: Container(
                  padding: EdgeInsets.all(6.w),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.remove,
                    color: Colors.white,
                    size: isTablet ? 16.w : 14.w,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongsList(List<Song> songs, BuildContext context) {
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

  Widget _buildSongListItem(Song song, int index, List<Song> songs, BuildContext context) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    final isPlaying = _isSongPlaying(playerController, song);
    final isLoaded = _isSongLoaded(playerController, song);

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      height: 160.h,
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

            Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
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
                        SizedBox(height: 8.h),

                        Text(
                          song.artist,
                          style: TextStyle(
                            color: Colors.grey[300],
                            fontSize: 14.sp,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4.h),

                        if (song.album != null && song.album!.isNotEmpty)
                          Text(
                            'Album: ${song.album!}',
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: 12.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        SizedBox(height: 2.h),

                        if (song.category != null && song.category!.isNotEmpty)
                          Text(
                            'Genre: ${song.category!}',
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: 12.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        SizedBox(height: 2.h),

                        if (song.producers.isNotEmpty)
                          Text(
                            'Prod: ${song.producers.join(", ")}',
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: 11.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        SizedBox(height: 4.h),

                        Row(
                          children: [
                            Icon(Icons.play_arrow, size: 14.w, color: Colors.lightGreenAccent),
                            SizedBox(width: 4.w),
                            Text(
                              '${song.plays} plays',
                              style: TextStyle(color: Colors.lightGreenAccent, fontSize: 12.sp),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: Icon(Icons.remove_circle, color: Colors.red, size: 28.w),
                        onPressed: () => _removeSongFromPlaylist(song.id),
                      ),
                      SizedBox(height: 8.h),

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
                'Failed to Load Playlist',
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
                'No Playlist Available',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for playlist information!',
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