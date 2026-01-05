import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/features/album/album_detail_screen.dart';
import 'package:spyda_music/core/models/producer_album_model.dart';

enum AlbumSortOption { alphabetical, dateAdded }

class ProducerAlbumsScreen extends StatefulWidget {
  final String producerSlug;
  final String producerName;

  const ProducerAlbumsScreen({
    Key? key,
    required this.producerSlug,
    required this.producerName,
  }) : super(key: key);

  @override
  State<ProducerAlbumsScreen> createState() => _ProducerAlbumsScreenState();
}

class _ProducerAlbumsScreenState extends State<ProducerAlbumsScreen> {
  late Future<Map<String, dynamic>> _albumsFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true;
  AlbumSortOption _sortOption = AlbumSortOption.dateAdded;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _albumsFuture = _fetchAlbums();
  }

  Future<Map<String, dynamic>> _fetchAlbums() async {
    try {
      final response = await _apiService.fetchProducerAlbums(widget.producerSlug);
      debugPrint('API Response received for producer albums');

      // Return the response as-is for parsing in FutureBuilder
      return response;
    } catch (e) {
      debugPrint('Error in _fetchAlbums: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchAlbums(); // Retry on error
    }
  }

  List<ProducerAlbum> _parseAlbumsData(Map<String, dynamic> responseData) {
    List<ProducerAlbum> albums = [];

    try {
      // Handle the actual response structure: data -> albums -> data
      if (responseData.containsKey('data') && responseData['data'] is Map) {
        final dataMap = responseData['data'] as Map<String, dynamic>;

        if (dataMap.containsKey('albums') && dataMap['albums'] is Map) {
          final albumsMap = dataMap['albums'] as Map<String, dynamic>;

          if (albumsMap.containsKey('data') && albumsMap['data'] is List) {
            // This is the correct structure: data -> albums -> data
            albums = (albumsMap['data'] as List)
                .map((album) => ProducerAlbum.fromJson(album))
                .toList();

            // Apply selected sorting
            switch (_sortOption) {
              case AlbumSortOption.alphabetical:
                albums.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
                break;
              case AlbumSortOption.dateAdded:
                albums.sort((a, b) => b.id.compareTo(a.id));
                break;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error parsing albums data: $e');
    }

    return albums;
  }

  Future<void> _refreshData() async {
    setState(() {
      _isRefreshing = true;
    });

    try {
      final newData = await _fetchAlbums();
      setState(() {
        _albumsFuture = Future.value(newData);
      });
    } catch (e) {
      debugPrint('Refresh failed: $e');
    } finally {
      setState(() {
        _isRefreshing = false;
      });
    }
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
            // Custom App Bar with back button and title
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
                  Expanded(
                    child: Text(
                      '${widget.producerName} - Albums',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Sort button
                  PopupMenuButton<AlbumSortOption>(
                    icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                    onSelected: (AlbumSortOption option) {
                      setState(() {
                        _sortOption = option;
                        _albumsFuture = _albumsFuture.then((data) {
                          final albums = _parseAlbumsData(data);
                          return data; // Return original data
                        });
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
                    ],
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
                      width: 16.w,
                      height: 16.w,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                        : Icon(Icons.refresh, color: Colors.white, size: 20.w),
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
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _albumsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting && !_isRefreshing) {
                      return _buildLoadingScreen();
                    }

                    if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error!);
                    }

                    if (!snapshot.hasData) {
                      return _buildEmptyState();
                    }

                    try {
                      final albums = _parseAlbumsData(snapshot.data!);

                      if (albums.isEmpty) {
                        return _buildNoAlbumsState();
                      }

                      return _isGridView
                          ? _buildAlbumsGrid(albums)
                          : _buildAlbumsList(albums);
                    } catch (e) {
                      debugPrint('Parsing error: $e');
                      return _buildErrorState(e);
                    }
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

  Widget _buildAlbumsGrid(List<ProducerAlbum> albums) {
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
        final itemHeight = itemWidth * 1.2;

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

  Widget _buildAlbumCard(ProducerAlbum album, bool isTablet) {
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
                    );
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

  Widget _buildAlbumsList(List<ProducerAlbum> albums) {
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

  Widget _buildAlbumListItem(ProducerAlbum album) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      height: 100.h,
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
                    );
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

  Widget _buildNoAlbumsState() {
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
                'This producer hasn\'t released any albums yet',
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
                'No Album Information',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Unable to load album data',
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
                  'Try Again',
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