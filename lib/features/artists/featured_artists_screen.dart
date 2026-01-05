import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:spyda_music/core/models/artist_model.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../artists/artist_detail_screen.dart';

enum SortOption { alphabetical, dateAdded, featured }

class FeaturedArtistsScreen extends StatefulWidget {
  const FeaturedArtistsScreen({Key? key}) : super(key: key);

  @override
  State<FeaturedArtistsScreen> createState() => _FeaturedArtistsScreenState();
}

class _FeaturedArtistsScreenState extends State<FeaturedArtistsScreen>
    with RouteAware {
  late Future<List<Artist>> _featuredArtistsFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true; // Grid view as default
  SortOption _sortOption = SortOption.dateAdded; // default

  @override
  void initState() {
    super.initState();
    _featuredArtistsFuture = _fetchFeaturedArtists();
  }

  @override
  void didPopNext() {
    _refreshData();
    super.didPopNext();
  }

  Future<List<Artist>> _fetchFeaturedArtists() async {
    try {
      final response = await _apiService.fetchFeaturedArtists();
      final artists = response.map((item) => Artist.fromJson(item)).toList();
      return _sortArtists(artists, _sortOption);
    } catch (e) {
      debugPrint('Error fetching featured artists: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchFeaturedArtists();
    }
  }

  List<Artist> _sortArtists(List<Artist> artists, SortOption option) {
    final sortedArtists = List<Artist>.from(artists);

    sortedArtists.sort((a, b) {
      switch (option) {
        case SortOption.alphabetical:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case SortOption.dateAdded:
          return b.id.compareTo(a.id);
        case SortOption.featured:
          if (a.isFeatured && !b.isFeatured) return -1;
          if (!a.isFeatured && b.isFeatured) return 1;
          return b.id.compareTo(a.id);
      }
    });

    return sortedArtists;
  }

  Future<void> _refreshData() async {
    setState(() {
      _featuredArtistsFuture = _fetchFeaturedArtists();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  // ✅ UPDATED: force rebuild when returning from ArtistDetailScreen (no API refresh required)
  Future<void> _openArtistDetail(Artist artist) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArtistDetailScreen(artistSlug: artist.slug),
      ),
    );

    // ✅ Force UI rebuild when returning (matches Producer fix)
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Clean App Bar (no title/back)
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
                        _featuredArtistsFuture = _fetchFeaturedArtists();
                      });
                    },
                    itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<SortOption>>[
                      PopupMenuItem<SortOption>(
                        value: SortOption.dateAdded,
                        child: Text('Newest First',
                            style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<SortOption>(
                        value: SortOption.alphabetical,
                        child: Text('Name (A-Z)',
                            style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<SortOption>(
                        value: SortOption.featured,
                        child: Text('Featured First',
                            style: TextStyle(fontSize: 14.sp)),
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
                child: FutureBuilder<List<Artist>>(
                  future: _featuredArtistsFuture,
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

                    final artists = snapshot.data!;

                    return _isGridView
                        ? _buildArtistGrid(artists)
                        : _buildArtistList(artists);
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
              'Loading Featured Artists...',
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

  Widget _buildArtistGrid(List<Artist> artists) {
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
        final availableWidth =
            screenWidth - (2 * padding) - (spacing * (crossAxisCount - 1));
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
            itemCount: artists.length,
            itemBuilder: (context, index) {
              final artist = artists[index];
              return _buildArtistCard(artist, isTablet);
            },
          ),
        );
      },
    );
  }

  Widget _buildArtistCard(Artist artist, bool isTablet) {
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
                imageUrl: artist.image ?? '',
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.person,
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
                    stops: const [0.0, 0.3, 0.6, 0.8, 1.0],
                  ),
                ),
              ),
            ),
            if (artist.isFeatured)
              Positioned(
                top: isTablet ? 12.w : 10.w,
                right: isTablet ? 12.w : 10.w,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 8.w : 6.w,
                    vertical: isTablet ? 4.h : 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(isTablet ? 8.r : 6.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 4.r,
                        offset: Offset(0, 2.h),
                      ),
                    ],
                  ),
                  child: Text(
                    'FEATURED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isTablet ? 10.sp : 9.sp,
                      fontWeight: FontWeight.bold,
                    ),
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
                      artist.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTablet ? 16.sp : 14.sp,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (artist.copyright != null &&
                        artist.copyright!.isNotEmpty) ...[
                      SizedBox(height: isTablet ? 4.h : 3.h),
                      Text(
                        artist.copyright!,
                        style: TextStyle(
                          color: Colors.grey[300],
                          fontSize: isTablet ? 12.sp : 11.sp,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  // ✅ UPDATED
                  onTap: () => _openArtistDetail(artist),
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

  Widget _buildArtistList(List<Artist> artists) {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: ListView.builder(
        itemCount: artists.length,
        itemBuilder: (context, index) {
          final artist = artists[index];
          return _buildArtistListItem(artist);
        },
      ),
    );
  }

  Widget _buildArtistListItem(Artist artist) {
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
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: artist.image ?? '',
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(
                      Icons.person,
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
            if (artist.isFeatured)
              Positioned(
                top: 10.h,
                right: 10.w,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(6.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 4.r,
                        offset: Offset(0, 2.h),
                      ),
                    ],
                  ),
                  child: Text(
                    'FEATURED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.sp,
                      fontWeight: FontWeight.bold,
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
                    stops: const [0.0, 0.4, 0.7, 1.0],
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
                        Text(
                          artist.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (artist.copyright != null &&
                            artist.copyright!.isNotEmpty) ...[
                          SizedBox(height: 2.h),
                          Text(
                            artist.copyright!,
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: 12.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.white,
                    size: 24.w,
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  // ✅ UPDATED
                  onTap: () => _openArtistDetail(artist),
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
                'Failed to Load Featured Artists',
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
                  padding:
                  EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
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
              Icon(Icons.people_alt_outlined,
                  size: 80.w, color: Colors.grey[700]),
              SizedBox(height: 24.h),
              Text(
                'No Featured Artists Available',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for new featured artists!',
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
                  padding:
                  EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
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
