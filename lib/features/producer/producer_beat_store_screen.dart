import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:spyda_music/features/producer/producer_beat_store_detail_screen.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/producer_beat_store.dart';

enum BeatSortOption { newest, popular, alphabetical }

class BeatStoreScreen extends StatefulWidget {
  final String producerSlug;
  final String producerName;

  const BeatStoreScreen({
    Key? key,
    required this.producerSlug,
    required this.producerName,
  }) : super(key: key);

  @override
  State<BeatStoreScreen> createState() => _BeatStoreScreenState();
}

class _BeatStoreScreenState extends State<BeatStoreScreen> {
  late Future<ProducerBeatStoreResponse> _beatStoreFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true;
  BeatSortOption _sortOption = BeatSortOption.newest;
  String _currentFilter = 'all';

  @override
  void initState() {
    super.initState();
    _beatStoreFuture = _fetchBeatStoreWithRetry();
  }

  Future<ProducerBeatStoreResponse> _fetchBeatStoreWithRetry() async {
    try {
      final response = await _apiService.fetchProducerBeatStore(widget.producerSlug);
      return _applySorting(response);
    } catch (e) {
      debugPrint('Error fetching beat store: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchBeatStoreWithRetry();
    }
  }

  ProducerBeatStoreResponse _applySorting(ProducerBeatStoreResponse response) {
    final beats = response.data.beatStore.data;

    switch (_sortOption) {
      case BeatSortOption.newest:
        beats.sort((a, b) => b.id.compareTo(a.id));
        break;
      case BeatSortOption.popular:
      // Implement your popularity sorting logic here
      // For now, sorting by id as placeholder
        beats.sort((a, b) => b.id.compareTo(a.id));
        break;
      case BeatSortOption.alphabetical:
        beats.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
    }

    // Apply filter if needed
    if (_currentFilter != 'all') {
      // You can implement filter logic here based on _currentFilter
      // For example:
      // beats = beats.where((beat) => beat.categoryName.toLowerCase().contains(_currentFilter)).toList();
    }

    return response;
  }

  Future<void> _refreshData() async {
    setState(() {
      _beatStoreFuture = _fetchBeatStoreWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  void _setFilter(String filter) {
    setState(() {
      _currentFilter = filter;
      _beatStoreFuture = _fetchBeatStoreWithRetry();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Custom App Bar
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                children: [
                  // Back button
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white, size: 24.w),
                    onPressed: () => Navigator.pop(context),
                  ),
                  SizedBox(width: 8.w),
                  // Producer name title
                  Expanded(
                    child: Text(
                      '${widget.producerName} - Beat Store',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Sort dropdown
                  PopupMenuButton<BeatSortOption>(
                    icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                    onSelected: (BeatSortOption option) {
                      setState(() {
                        _sortOption = option;
                        _beatStoreFuture = _fetchBeatStoreWithRetry();
                      });
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<BeatSortOption>>[
                      PopupMenuItem<BeatSortOption>(
                        value: BeatSortOption.newest,
                        child: Text('Newest', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<BeatSortOption>(
                        value: BeatSortOption.popular,
                        child: Text('Popular', style: TextStyle(fontSize: 14.sp)),
                      ),
                      PopupMenuItem<BeatSortOption>(
                        value: BeatSortOption.alphabetical,
                        child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp)),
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

            // Filter buttons - Horizontal scrolling
            Container(
              height: 50.h,
              color: Colors.black,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                children: [
                  SizedBox(width: 4.w),
                  _buildFilterButton('All', _currentFilter == 'all'),
                  SizedBox(width: 8.w),
                  _buildFilterButton('Popular', _currentFilter == 'popular'),
                  SizedBox(width: 8.w),
                  _buildFilterButton('New', _currentFilter == 'new'),
                  SizedBox(width: 8.w),
                  _buildFilterButton('Hip Hop', _currentFilter == 'hiphop'),
                  SizedBox(width: 8.w),
                  _buildFilterButton('R&B', _currentFilter == 'rnb'),
                  SizedBox(width: 8.w),
                  _buildFilterButton('Afrobeats', _currentFilter == 'afrobeats'),
                  SizedBox(width: 8.w),
                  _buildFilterButton('Dancehall', _currentFilter == 'dancehall'),
                  SizedBox(width: 4.w),
                ],
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshData,
                color: Colors.red,
                backgroundColor: Colors.black,
                child: FutureBuilder<ProducerBeatStoreResponse>(
                  future: _beatStoreFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingScreen();
                    }

                    if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error!);
                    }

                    if (!snapshot.hasData || snapshot.data!.data.beatStore.data.isEmpty) {
                      return _buildEmptyState();
                    }

                    final beats = snapshot.data!.data.beatStore.data;

                    return _isGridView
                        ? _buildBeatGrid(beats)
                        : _buildBeatList(beats);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(String text, bool isActive) {
    return ElevatedButton(
      onPressed: () => _setFilter(text.toLowerCase().replaceAll(' ', '').replaceAll('&', '')),
      style: ElevatedButton.styleFrom(
        backgroundColor: isActive ? Colors.red : Colors.grey[900],
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        elevation: 0,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w500,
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
              'Loading Beats...',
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

  Widget _buildBeatGrid(List<ProducerBeatStoreItem> beats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isLandscape = screenWidth > constraints.maxHeight;
        final isTablet = screenWidth > 600;

        // Fixed grid count based on screen size
        int crossAxisCount;
        if (isTablet) {
          crossAxisCount = isLandscape ? 6 : 4; // Tablet: 4 portrait, 6 landscape
        } else {
          crossAxisCount = isLandscape ? 4 : 3; // Mobile: 3 portrait, 4 landscape
        }

        final spacing = isTablet ? 16.w : 12.w;
        final padding = isTablet ? 16.w : 12.w;

        return Container(
          color: Colors.black,
          padding: EdgeInsets.all(padding),
          child: GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: 0.75, // Better aspect ratio for beat cards
            ),
            itemCount: beats.length,
            itemBuilder: (context, index) {
              final beat = beats[index];
              return _buildBeatCard(beat, isTablet);
            },
          ),
        );
      },
    );
  }

  Widget _buildBeatCard(ProducerBeatStoreItem beat, bool isTablet) {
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
                imageUrl: beat.image,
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

            // Content on top of image
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(isTablet ? 14.w : 12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      beat.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTablet ? 16.sp : 14.sp,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (beat.categoryName.isNotEmpty)
                      SizedBox(height: 4.h),
                    if (beat.categoryName.isNotEmpty)
                      Text(
                        'Genre: ${beat.categoryName}',
                        style: TextStyle(
                          color: Colors.grey[300],
                          fontSize: isTablet ? 13.sp : 12.sp,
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
                    _navigateToBeatDetail(beat);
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

  Widget _buildBeatList(List<ProducerBeatStoreItem> beats) {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: ListView.builder(
        itemCount: beats.length,
        itemBuilder: (context, index) {
          final beat = beats[index];
          return _buildBeatListItem(beat);
        },
      ),
    );
  }

  Widget _buildBeatListItem(ProducerBeatStoreItem beat) {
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
            // Background Image
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: beat.image,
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
                          beat.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (beat.categoryName.isNotEmpty)
                          SizedBox(height: 4.h),
                        if (beat.categoryName.isNotEmpty)
                          Text(
                            'Genre: ${beat.categoryName}',
                            style: TextStyle(
                              color: Colors.grey[300],
                              fontSize: 14.sp,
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
                    _navigateToBeatDetail(beat);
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

  void _navigateToBeatDetail(ProducerBeatStoreItem beat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProducerBeatStoreDetailScreen(
          productId: beat.id,
          producerName: widget.producerName,
          producerSlug: widget.producerSlug,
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
                'Failed to Load Beats',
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
                'No Beats Available',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for new beats!',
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