// features/favourites/favourite_screen.dart
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:spyda_music/core/widgets/player/mini_player.dart';
import 'package:spyda_music/core/widgets/player/full_screen_player.dart';
import 'package:spyda_music/core/widgets/player/player_controller.dart';
import 'package:spyda_music/services/api_service.dart';

import '../../core/models/favourite_music_model.dart';

enum SortOption { nameAsc, nameDesc, dateAdded }

class FavouriteScreen extends StatefulWidget {
  const FavouriteScreen({Key? key}) : super(key: key);

  @override
  State<FavouriteScreen> createState() => _FavouriteScreenState();
}

class _FavouriteScreenState extends State<FavouriteScreen> {
  late Future<FavouriteResponse> _favouritesFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true; // Grid view is default
  SortOption _sortOption = SortOption.dateAdded;

  @override
  void initState() {
    super.initState();
    _favouritesFuture = _fetchFavouritesWithRetry();
  }

  Future<FavouriteResponse> _fetchFavouritesWithRetry() async {
    try {
      final response = await _apiService.fetchFavourites();
      final favourites = response.favouriteMusic;

      // Apply sorting - create a new list to avoid modifying the original
      final sortedFavourites = List<FavouriteMusic>.from(favourites);

      switch (_sortOption) {
        case SortOption.nameAsc:
          sortedFavourites.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          break;
        case SortOption.nameDesc:
          sortedFavourites.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
          break;
        case SortOption.dateAdded:
          sortedFavourites.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          break;
      }

      // Create a new FavouriteResponse with sorted list
      // Assuming FavouriteResponse has only favouriteMusic property
      // If it has more properties, you'll need to adjust this
      return FavouriteResponse(favouriteMusic: sortedFavourites, headerImage: '');
    } catch (e) {
      debugPrint('Error fetching favourites: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchFavouritesWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _favouritesFuture = _fetchFavouritesWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  void _showDeleteDialog(FavouriteMusic music) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text(
          'Remove Favourite',
          style: TextStyle(color: Colors.white, fontSize: 16.sp),
        ),
        content: Text(
          'Are you sure you want to remove "${music.name}" from favourites?',
          style: TextStyle(color: Colors.white, fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white, fontSize: 14.sp),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteFavourite(music.musicId);
            },
            child: Text(
              'Remove',
              style: TextStyle(color: Colors.red, fontSize: 14.sp),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteFavourite(int musicId) async {
    try {
      await _apiService.deleteFavourite(musicId);
      _refreshData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Removed from favourites'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _playSong(FavouriteMusic music) {
    final player = Provider.of<PlayerController>(context, listen: false);
    final song = music.toSong();
    player.playSong(song);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const FullScreenPlayer(),
      ),
    );
  }

  bool _isMusicPlaying(FavouriteMusic music) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    return playerController.currentSong?.id == music.musicId && playerController.isPlaying;
  }

  bool _isMusicLoaded(FavouriteMusic music) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    return playerController.currentSong?.id == music.musicId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Clean App Bar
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
                  SizedBox(width: 12.w),
                  // Title
                  Text(
                    'My Favourites',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Spacer(),
                  // Sort button
                  PopupMenuButton<SortOption>(
                    icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                    onSelected: (SortOption option) {
                      setState(() {
                        _sortOption = option;
                        _favouritesFuture = _fetchFavouritesWithRetry();
                      });
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
                      PopupMenuItem<SortOption>(
                        value: SortOption.nameAsc,
                        child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<SortOption>(
                        value: SortOption.nameDesc,
                        child: Text('Name (Z-A)', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<SortOption>(
                        value: SortOption.dateAdded,
                        child: Text('Newest First', style: TextStyle(fontSize: 14.sp)),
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
                child: FutureBuilder<FavouriteResponse>(
                  future: _favouritesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingScreen();
                    }

                    if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error!);
                    }

                    if (!snapshot.hasData || snapshot.data!.favouriteMusic.isEmpty) {
                      return _buildEmptyState();
                    }

                    return _isGridView
                        ? _buildFavouritesGrid(snapshot.data!.favouriteMusic)
                        : _buildFavouritesList(snapshot.data!.favouriteMusic);
                  },
                ),
              ),
            ),
            const MiniPlayer(),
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
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                strokeWidth: 3.0,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Loading Favourites...',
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

  Widget _buildFavouritesGrid(List<FavouriteMusic> favourites) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isLandscape = screenWidth > constraints.maxHeight;
        final isTablet = screenWidth > 600;

        // Dynamic grid calculation based on screen size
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
            itemCount: favourites.length,
            itemBuilder: (context, index) {
              final music = favourites[index];
              return _buildFavouriteCard(music, isTablet);
            },
          ),
        );
      },
    );
  }

  Widget _buildFavouriteCard(FavouriteMusic music, bool isTablet) {
    final isPlaying = _isMusicPlaying(music);
    final isLoaded = _isMusicLoaded(music);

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
                imageUrl: music.image,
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
                    // Top row with time ago and heart
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Time ago badge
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
                            _getTimeAgo(music.createdAt),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isTablet ? 12.sp : 11.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        // Heart icon
                        Container(
                          padding: EdgeInsets.all(isTablet ? 6.w : 5.w),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.8),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.favorite,
                            color: Colors.red,
                            size: isTablet ? 16.w : 14.w,
                          ),
                        ),
                      ],
                    ),

                    // Bottom content area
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
                                music.name,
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
                        if (music.artistName.isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isTablet ? 8.w : 6.w,
                              vertical: isTablet ? 4.h : 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              music.artistName.toUpperCase(),
                              style: TextStyle(
                                color: Colors.grey[300],
                                fontSize: isTablet ? 12.sp : 10.sp,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Tap overlay with long press for delete
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _playSong(music),
                  onLongPress: () => _showDeleteDialog(music),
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

  Widget _buildFavouritesList(List<FavouriteMusic> favourites) {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: ListView.builder(
        itemCount: favourites.length,
        itemBuilder: (context, index) {
          final music = favourites[index];
          return _buildFavouriteListItem(music);
        },
      ),
    );
  }

  Widget _buildFavouriteListItem(FavouriteMusic music) {
    final isPlaying = _isMusicPlaying(music);
    final isLoaded = _isMusicLoaded(music);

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
            // Background Image
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: music.image,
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
                                music.name,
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
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            music.artistName.toUpperCase(),
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(height: 8.h),

                        // Info row
                        Row(
                          children: [
                            Icon(Icons.favorite, size: 14.w, color: Colors.red),
                            SizedBox(width: 4.w),
                            Text(
                              _getTimeAgo(music.createdAt),
                              style: TextStyle(color: Colors.white, fontSize: 12.sp),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Right side - Heart icon
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.favorite,
                          color: Colors.red,
                          size: 24.w,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Tap overlay with long press for delete
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _playSong(music),
                  onLongPress: () => _showDeleteDialog(music),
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
                'Failed to Load Favourites',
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
              Icon(Icons.favorite_border, size: 80.w, color: Colors.grey[700]),
              SizedBox(height: 24.h),
              Text(
                'No Favourites Yet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Start adding songs to your favourites!',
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

  String _getTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

// Animated Waveform Widget (same as in NewReleasesScreen)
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