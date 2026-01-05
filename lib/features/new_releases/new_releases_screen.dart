import 'package:flutter/material.dart';
import 'package:spyda_music/core/models/new_release_model.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/core/models/artist_model.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/models/song_model.dart';
import '../../core/widgets/player/player_controller.dart';
import '../../core/widgets/player/full_screen_player.dart'; // Add this import
import '../new_releases/new_release_detail_screen.dart';

enum SortOption { nameAsc, nameDesc, priceAsc, priceDesc, dateAdded }

class NewReleasesScreen extends StatefulWidget {
  const NewReleasesScreen({Key? key}) : super(key: key);

  @override
  State<NewReleasesScreen> createState() => _NewReleasesScreenState();
}

class _NewReleasesScreenState extends State<NewReleasesScreen> with RouteAware {
  late Future<List<NewRelease>> _newReleasesFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true; // Grid view is now default
  SortOption _sortOption = SortOption.dateAdded;

  @override
  void initState() {
    super.initState();
    _newReleasesFuture = _fetchNewReleasesWithRetry();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      // This will help detect when we return to this screen
    }
  }

  @override
  void didPopNext() {
    // Called when returning to this screen from another screen
    _refreshData();
    super.didPopNext();
  }

  Future<List<NewRelease>> _fetchNewReleasesWithRetry() async {
    try {
      final releases = await _apiService.fetchNewReleases();

      switch (_sortOption) {
        case SortOption.nameAsc:
          releases.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          break;
        case SortOption.nameDesc:
          releases.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
          break;
        case SortOption.priceAsc:
          releases.sort((a, b) => a.price.compareTo(b.price));
          break;
        case SortOption.priceDesc:
          releases.sort((a, b) => b.price.compareTo(a.price));
          break;
        case SortOption.dateAdded:
          releases.sort((a, b) => b.id.compareTo(a.id));
          break;
      }

      return releases;
    } catch (e) {
      debugPrint('Error fetching new releases: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchNewReleasesWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _newReleasesFuture = _fetchNewReleasesWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  bool _isReleasePlaying(NewRelease release) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    return playerController.currentSong?.id == release.id && playerController.isPlaying;
  }

  bool _isReleaseLoaded(NewRelease release) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    return playerController.currentSong?.id == release.id;
  }

  // New method to play song directly
  void _playSongDirectly(BuildContext context, NewRelease release) async {
    final playerController = Provider.of<PlayerController>(context, listen: false);

    // Create song from release
    final song = Song(
      id: release.id,
      title: release.name,
      artist: release.artistName ?? 'Unknown Artist',
      album: release.albumId,
      image: release.image,
      audioUrl: release.audioFile,
      price: release.price,
      plays: release.plays,
      isExplicit: release.isExplicit,
      isInstrumental: release.isInstrumental,
      isNewRelease: release.isNewRelease,
      producers: release.producers,
      category: release.category,
      isrcCode: release.isrcCode,
      copyright: release.copyright,
      publisher: release.publisher,
      createdAt: release.createdAt?.toIso8601String(),
    );

    // Check if same song is already loaded
    if (playerController.currentSong?.id == release.id) {
      if (playerController.isPlaying) {
        // If same song is playing, just navigate to full screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FullScreenPlayer(),
          ),
        );
      } else {
        // If same song is loaded but paused, play it and navigate
        playerController.play();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FullScreenPlayer(),
          ),
        );
      }
    } else {
      // Load and play new song, then navigate to full screen
      playerController.playSong(song);

      // Navigate to full screen player after a small delay
      await Future.delayed(const Duration(milliseconds: 300));

      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FullScreenPlayer(),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Clean App Bar without title and back button
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PopupMenuButton<SortOption>(
                    icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                    onSelected: (SortOption option) {
                      setState(() {
                        _sortOption = option;
                        _newReleasesFuture = _fetchNewReleasesWithRetry();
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
                        value: SortOption.priceAsc,
                        child: Text('Price (Low to High)', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<SortOption>(
                        value: SortOption.priceDesc,
                        child: Text('Price (High to Low)', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<SortOption>(
                        value: SortOption.dateAdded,
                        child: Text('Newest First', style: TextStyle(fontSize: 14.sp)),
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
                child: FutureBuilder<List<NewRelease>>(
                  future: _newReleasesFuture,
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

                    return _isGridView
                        ? _buildNewReleasesGrid(snapshot.data!)
                        : _buildNewReleasesList(snapshot.data!);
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
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                strokeWidth: 3.0,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Loading New Releases...',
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

  Widget _buildNewReleasesGrid(List<NewRelease> releases) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isLandscape = screenWidth > constraints.maxHeight;
        final isTablet = screenWidth > 600;

        // Dynamic grid calculation based on screen size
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
            itemCount: releases.length,
            itemBuilder: (context, index) {
              final release = releases[index];
              return _buildNewReleaseCard(release, isTablet);
            },
          ),
        );
      },
    );
  }

  Widget _buildNewReleaseCard(NewRelease release, bool isTablet) {
    final isPlaying = _isReleasePlaying(release);
    final isLoaded = _isReleaseLoaded(release);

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
                imageUrl: release.image,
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
                    // Top row with ALL badges together
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ALL badges in a row at the top right - N, I, EXPLICIT
                        Row(
                          children: [
                            // New release badge - N
                            if (release.isNewRelease)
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
                            if (release.isInstrumental)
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
                            if (release.isExplicit)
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
                                release.name,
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

                        // No badges at the bottom - all moved to top
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Tap overlay - Modified to play directly
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    _playSongDirectly(context, release);
                  },
                  onLongPress: () {
                    // Long press still opens detail screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NewReleaseDetailScreen(release: release),
                      ),
                    ).then((_) {
                      _refreshData();
                    });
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

  Widget _buildNewReleasesList(List<NewRelease> releases) {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: ListView.builder(
        itemCount: releases.length,
        itemBuilder: (context, index) {
          final release = releases[index];
          return _buildNewReleaseListItem(release, index);
        },
      ),
    );
  }

  Widget _buildNewReleaseListItem(NewRelease release, int index) {
    final isPlaying = _isReleasePlaying(release);
    final isLoaded = _isReleaseLoaded(release);

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      height: 140.h, // Fixed height for all list items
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
                imageUrl: release.image,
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
                      Colors.black.withOpacity(0.9),      // INCREASED from 0.8
                      Colors.black.withOpacity(0.7),      // INCREASED from 0.6
                      Colors.black.withOpacity(0.5),      // INCREASED from 0.4
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.4, 0.7, 1.0],          // Adjusted stops for smoother gradient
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
                                release.name,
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
                        if (release.artistName != null && release.artistName!.isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              release.artistName!.toUpperCase(),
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
                            Icon(Icons.play_arrow, size: 14.w, color: Colors.lightGreenAccent),
                            SizedBox(width: 4.w),
                            Text(
                              '${release.plays} plays',
                              style: TextStyle(color: Colors.lightGreenAccent, fontSize: 12.sp),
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
                          if (release.isNewRelease)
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
                          if (release.isInstrumental)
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
                          if (release.isExplicit)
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

            // Tap overlay - Modified to play directly
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    _playSongDirectly(context, release);
                  },
                  onLongPress: () {
                    // Long press still opens detail screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NewReleaseDetailScreen(release: release),
                      ),
                    ).then((_) {
                      _refreshData();
                    });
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
                'Failed to Load Releases',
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
                'No New Releases',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for fresh music!',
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