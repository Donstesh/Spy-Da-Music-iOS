import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/core/models/album_model.dart';
import 'package:spyda_music/services/api_service.dart';

import 'album_detail_screen.dart';

enum AlbumSortOption { alphabetical, dateAdded, publisher }

class AlbumScreen extends StatefulWidget {
  const AlbumScreen({Key? key}) : super(key: key);

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> with RouteAware {
  late Future<List<Album>> _albumsFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true; // Grid view as default
  AlbumSortOption _sortOption = AlbumSortOption.dateAdded; // Changed default to dateAdded

  @override
  void initState() {
    super.initState();
    _albumsFuture = _fetchAlbums();
  }

  @override
  void didPopNext() {
    _refreshData();
    super.didPopNext();
  }

  Future<List<Album>> _fetchAlbums() async {
    try {
      final response = await _apiService.fetchAlbums();
      debugPrint('API Response: ${response.runtimeType}');

      List<Album> albums = [];
      if (response is List<Album>) {
        albums = response;
      } else if (response is List) {
        albums = response.map((item) => Album.fromJson(item as Map<String, dynamic>)).toList();
      }

      // Apply selected sorting
      switch (_sortOption) {
        case AlbumSortOption.alphabetical:
          albums.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          break;
        case AlbumSortOption.dateAdded:
          albums.sort((a, b) => b.id.compareTo(a.id));
          break;
        case AlbumSortOption.publisher:
          albums.sort((a, b) {
            final aPublisher = a.publisher?.toLowerCase() ?? '';
            final bPublisher = b.publisher?.toLowerCase() ?? '';
            return aPublisher.compareTo(bPublisher);
          });
          break;
      }

      return albums;
    } catch (e) {
      debugPrint('Error in _fetchAlbums: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchAlbums();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _albumsFuture = _fetchAlbums();
    });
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
            // Clean App Bar without title and back button - ADAPTED FROM BROWSE MUSIC SCREEN
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PopupMenuButton<AlbumSortOption>(
                    icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                    onSelected: (AlbumSortOption option) {
                      setState(() {
                        _sortOption = option;
                        _albumsFuture = _fetchAlbums();
                      });
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<AlbumSortOption>>[
                      PopupMenuItem<AlbumSortOption>(
                        value: AlbumSortOption.dateAdded,
                        child: Text('Newest First', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<AlbumSortOption>(
                        value: AlbumSortOption.alphabetical,
                        child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<AlbumSortOption>(
                        value: AlbumSortOption.publisher,
                        child: Text('By Publisher', style: TextStyle(fontSize: 14.sp)),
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
                color: Colors.red, // Changed from white to red for consistency
                backgroundColor: Colors.black,
                child: FutureBuilder<List<Album>>(
                  future: _albumsFuture,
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
                        ? _buildAlbumGrid(snapshot.data!)
                        : _buildAlbumList(snapshot.data!);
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
              'Loading Albums...',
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

  Widget _buildAlbumGrid(List<Album> albums) {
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
        final itemHeight = itemWidth * 1.2; // Slightly taller for better content display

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
            itemCount: albums.length,
            itemBuilder: (context, index) {
              final album = albums[index];
              return _buildAlbumCard(album, isTablet);
            },
          ),
        );
      },
    );
  }

  Widget _buildAlbumCard(Album album, bool isTablet) {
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
                imageUrl: album.image,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.album,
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

            // Content on top of image
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(isTablet ? 14.w : 12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      album.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTablet ? 16.sp : 14.sp,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (album.publisher != null && album.publisher!.isNotEmpty)
                      SizedBox(height: isTablet ? 4.h : 3.h),
                    if (album.publisher != null && album.publisher!.isNotEmpty)
                      Text(
                        album.publisher!,
                        style: TextStyle(
                          color: Colors.grey[300],
                          fontSize: isTablet ? 12.sp : 11.sp,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AlbumDetailScreen(albumSlug: album.slug),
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

  Widget _buildAlbumList(List<Album> albums) {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: ListView.builder(
        itemCount: albums.length,
        itemBuilder: (context, index) {
          final album = albums[index];
          return _buildAlbumListItem(album);
        },
      ),
    );
  }

  Widget _buildAlbumListItem(Album album) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      height: 100.h, // Fixed height for list items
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
                imageUrl: album.image,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.album,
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
                        Text(
                          album.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (album.publisher != null && album.publisher!.isNotEmpty)
                          SizedBox(height: 2.h),
                        if (album.publisher != null && album.publisher!.isNotEmpty)
                          Text(
                            album.publisher!,
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: 12.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),

                  // Right side arrow
                  Icon(
                    Icons.chevron_right,
                    color: Colors.white,
                    size: 24.w,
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
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AlbumDetailScreen(albumSlug: album.slug),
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
                'Failed to Load Albums',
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
              Icon(Icons.album_outlined, size: 80.w, color: Colors.grey[700]),
              SizedBox(height: 24.h),
              Text(
                'No Albums Available',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for new albums!',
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