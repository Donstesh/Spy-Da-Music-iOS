import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../core/models/browse_category_model.dart';
import '../../core/models/song_model.dart';
import '../../core/widgets/player/full_screen_player.dart';
import '../../core/widgets/player/player_controller.dart';
import '../../services/api_service.dart';

class BrowseCategoryDetailScreen extends StatefulWidget {
  final String categorySlug;

  const BrowseCategoryDetailScreen({Key? key, required this.categorySlug}) : super(key: key);

  @override
  State<BrowseCategoryDetailScreen> createState() => _BrowseCategoryDetailScreenState();
}

class _BrowseCategoryDetailScreenState extends State<BrowseCategoryDetailScreen> {
  late Future<BrowseCategory> _categoryFuture;
  bool _isGridView = true; // Grid view default

  @override
  void initState() {
    super.initState();
    _categoryFuture = _fetchCategoryWithRetry();
  }

  Future<BrowseCategory> _fetchCategoryWithRetry() async {
    try {
      return await ApiService().fetchBrowseCategoryDetail(widget.categorySlug);
    } catch (e) {
      await Future.delayed(const Duration(seconds: 1));
      return _fetchCategoryWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _categoryFuture = _fetchCategoryWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  // ✅ Safe ID compare (handles String vs int mismatch)
  bool _sameSongId(dynamic a, dynamic b) {
    if (a == null || b == null) return false;
    return a.toString() == b.toString();
  }

  void _openPlayer(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FullScreenPlayer()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Custom AppBar
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white, size: 20.w),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: FutureBuilder<BrowseCategory>(
                      future: _categoryFuture,
                      builder: (context, snapshot) {
                        final title = snapshot.hasData ? snapshot.data!.name : 'Loading...';
                        return Text(
                          title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        );
                      },
                    ),
                  ),
                  SizedBox(width: 8.w),
                  IconButton(
                    icon: Icon(Icons.refresh, color: Colors.white, size: 20.w),
                    onPressed: _refreshData,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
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
                ],
              ),
            ),

            Expanded(
              child: FutureBuilder<BrowseCategory>(
                future: _categoryFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return _buildLoadingScreen();
                  if (snapshot.hasError) return _buildErrorState(snapshot.error!);
                  if (!snapshot.hasData) return _buildEmptyState();

                  final category = snapshot.data!;

                  return Column(
                    children: [
                      _buildTopSection(category, isLandscape),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _refreshData,
                          color: Colors.red,
                          backgroundColor: Colors.black,
                          child: _buildSongsSection(category, context, isLandscape),
                        ),
                      ),
                    ],
                  );
                },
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
              'Loading Category...',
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

  // ✅ Top section unchanged (your existing layout)
  Widget _buildTopSection(BrowseCategory category, bool isLandscape) {
    final hasDesc = category.description != null && category.description!.isNotEmpty;
    final hasTracks = category.songs != null && category.songs!.isNotEmpty;

    if (isLandscape) {
      return Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 16.w),
        child: Row(
          children: [
            _categoryImage(category, size: 95.w),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 6.h),
                  if (hasTracks)
                    Text(
                      '${category.songs!.length} ${category.songs!.length == 1 ? 'Track' : 'Tracks'}',
                      style: TextStyle(
                        color: Colors.grey[300],
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            if (hasTracks)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isGridView ? Icons.grid_view : Icons.list,
                      color: Colors.white,
                      size: 14.w,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      _isGridView ? 'Grid' : 'List',
                      style: TextStyle(color: Colors.white, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 16.w),
      child: Column(
        children: [
          _categoryImage(category, size: 150.w),
          SizedBox(height: 12.h),
          Text(
            category.name,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 8.h),
          if (hasDesc)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Text(
                category.description!,
                style: TextStyle(color: Colors.grey[400], fontSize: 13.sp),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          SizedBox(height: 12.h),
          if (hasTracks)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${category.songs!.length} ${category.songs!.length == 1 ? 'Track' : 'Tracks'}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: Colors.grey[800],
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isGridView ? Icons.grid_view : Icons.list,
                          color: Colors.white,
                          size: 14.w,
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          _isGridView ? 'Grid' : 'List',
                          style: TextStyle(color: Colors.white, fontSize: 12.sp),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _categoryImage(BrowseCategory category, {required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 8.r,
            spreadRadius: 2.r,
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.r),
        child: (category.image ?? '').isNotEmpty
            ? CachedNetworkImage(
          imageUrl: category.image!,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: Colors.grey[800],
            child: Center(
              child: Icon(Icons.music_note, color: Colors.grey[600], size: 40.w),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            color: Colors.grey[800],
            child: Center(
              child: Icon(Icons.error, color: Colors.grey[600], size: 40.w),
            ),
          ),
        )
            : Container(
          color: Colors.grey[800],
          child: Center(
            child: Icon(Icons.music_note, color: Colors.grey[600], size: 48.w),
          ),
        ),
      ),
    );
  }

  Widget _buildSongsSection(BrowseCategory category, BuildContext context, bool isLandscape) {
    if (category.songs == null || category.songs!.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_off, size: 60.w, color: Colors.grey[700]),
            SizedBox(height: 16.h),
            Text(
              'No tracks available',
              style: TextStyle(color: Colors.grey[400], fontSize: 16.sp),
            ),
          ],
        ),
      );
    }

    // ✅ KEY FIX: rebuild tiles whenever PlayerController changes (NO REFRESH NEEDED)
    return Consumer<PlayerController>(
      builder: (context, player, child) {
        return _isGridView
            ? _buildGridView(category.songs!, context, isLandscape, player)
            : _buildListView(category.songs!, context, player);
      },
    );
  }

  Widget _buildGridView(List<Song> songs, BuildContext context, bool isLandscape, PlayerController player) {
    final crossAxisCount = isLandscape ? 4 : 3;
    final crossAxisSpacing = isLandscape ? 10.w : 12.w;
    final mainAxisSpacing = isLandscape ? 10.h : 12.h;
    final childAspectRatio = isLandscape ? 0.85 : 0.75;

    return GridView.builder(
      padding: EdgeInsets.all(isLandscape ? 12.w : 16.w),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return _buildGridItem(song, songs, context, index, player);
      },
    );
  }

  // ✅ UPDATED: RED EQ always shows for CURRENT SONG (even when returning)
  Widget _buildGridItem(Song song, List<Song> playlist, BuildContext context, int index, PlayerController player) {
    final isCurrentSong = _sameSongId(player.currentSong?.id, song.id);
    final isPlaying = isCurrentSong && player.isPlaying;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.r),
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
                    child: Icon(Icons.music_note, color: Colors.grey[600], size: 40.w),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(Icons.error, color: Colors.grey[600], size: 40.w),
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

            // ✅ ALWAYS show EQ for current song (no white note)
            if (isCurrentSong)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(isPlaying ? 0.60 : 0.45),
                  child: Center(
                    child: AnimatedWaveform(
                      color: Colors.red,
                      size: isPlaying ? 46.w : 40.w,
                    ),
                  ),
                ),
              ),

            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 4.w,
                          children: [
                            if (song.isNewRelease)
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [Colors.green.shade600, Colors.green.shade400]),
                                  borderRadius: BorderRadius.circular(4.r),
                                ),
                                child: Text(
                                  'N',
                                  style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.bold),
                                ),
                              ),
                            if (song.isExplicit)
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4.r)),
                                child: Text(
                                  'E',
                                  style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.bold),
                                ),
                              ),
                            if (song.isInstrumental)
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [Colors.purple.shade600, Colors.purpleAccent]),
                                  borderRadius: BorderRadius.circular(4.r),
                                ),
                                child: Text(
                                  'I',
                                  style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            '£${song.price.toStringAsFixed(2)}',
                            style: TextStyle(color: Colors.white, fontSize: 12.sp, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (isCurrentSong)
                              Icon(Icons.equalizer, color: Colors.red, size: 14.w),
                            if (isCurrentSong) SizedBox(width: 4.w),
                            Expanded(
                              child: Text(
                                song.title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          song.artist,
                          style: TextStyle(color: Colors.grey[300], fontSize: 12.sp),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 8.h),
                        Row(
                          children: [
                            Icon(Icons.play_arrow, size: 10.w, color: Colors.lightGreenAccent),
                            SizedBox(width: 2.w),
                            Text(
                              '${song.plays}',
                              style: TextStyle(color: Colors.lightGreenAccent, fontSize: 10.sp),
                            ),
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
                    final playerCtrl = Provider.of<PlayerController>(context, listen: false);
                    playerCtrl.playPlaylist(playlist, startIndex: index);
                    _openPlayer(context);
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

  Widget _buildListView(List<Song> songs, BuildContext context, PlayerController player) {
    return ListView.builder(
      padding: EdgeInsets.all(16.w),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return _buildSongTrack(song, songs, context, index, player);
      },
    );
  }

  // ✅ UPDATED: list tile badge always shows EQ for current song (no refresh)
  Widget _buildSongTrack(Song song, List<Song> playlist, BuildContext context, int index, PlayerController player) {
    final isCurrentSong = _sameSongId(player.currentSong?.id, song.id);
    final isPlaying = isCurrentSong && player.isPlaying;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isCurrentSong ? Colors.grey[800] : Colors.grey[900],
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
      child: ListTile(
        contentPadding: EdgeInsets.all(12.w),
        leading: Stack(
          children: [
            Container(
              width: 56.w,
              height: 56.h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 4.r,
                    offset: Offset(0, 2.h),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: CachedNetworkImage(
                  imageUrl: song.image,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[800],
                    child: Center(child: Icon(Icons.music_note, color: Colors.white, size: 20.w)),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[800],
                    child: Center(child: Icon(Icons.error, color: Colors.white, size: 20.w)),
                  ),
                ),
              ),
            ),

            if (isCurrentSong)
              Positioned(
                top: -2.h,
                right: -2.w,
                child: Container(
                  padding: EdgeInsets.all(4.w),
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                  child: SizedBox(
                    width: 14.w,
                    height: 14.w,
                    child: AnimatedWaveform(
                      color: Colors.white,
                      size: 14.w,
                    ),
                  ),
                ),
              ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                song.title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  fontWeight: isCurrentSong ? FontWeight.bold : FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isCurrentSong)
              Padding(
                padding: EdgeInsets.only(left: 6.w),
                child: SizedBox(
                  width: 22.w,
                  height: 12.h,
                  child: AnimatedWaveform(
                    color: Colors.red,
                    size: isPlaying ? 18.w : 16.w,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Row(
          children: [
            Icon(Icons.play_arrow, size: 12.w, color: Colors.lightGreenAccent),
            SizedBox(width: 2.w),
            Text('${song.plays}', style: TextStyle(color: Colors.lightGreenAccent, fontSize: 11.sp)),
            SizedBox(width: 8.w),
            if (song.isNewRelease)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                margin: EdgeInsets.only(right: 4.w),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.green.shade600, Colors.green.shade400]),
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Text('N', style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.bold)),
              ),
            if (song.isExplicit)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                margin: EdgeInsets.only(right: 4.w),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4.r)),
                child: Text('E', style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.bold)),
              ),
            Expanded(
              child: Text(
                '• ${song.artist}',
                style: TextStyle(color: Colors.grey[500], fontSize: 10.sp),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        trailing: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
          decoration: BoxDecoration(color: Colors.black.withOpacity(0.8), borderRadius: BorderRadius.circular(20.r)),
          child: Text(
            '£${song.price.toStringAsFixed(2)}',
            style: TextStyle(color: Colors.white, fontSize: 12.sp, fontWeight: FontWeight.bold),
          ),
        ),
        onTap: () {
          final playerCtrl = Provider.of<PlayerController>(context, listen: false);
          playerCtrl.playPlaylist(playlist, startIndex: index);
          _openPlayer(context);
        },
        dense: true,
      ),
    );
  }

  Widget _buildErrorState(dynamic error) {
    String errorMessage = 'Failed to load category details';
    if (error.toString().contains('Category not found')) {
      errorMessage = 'Category not found';
    } else if (error is TypeError) {
      errorMessage = 'Data format error. Please try again later.';
    }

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
                errorMessage,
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
                'No Category Available',
                style: TextStyle(color: Colors.white, fontSize: 20.sp, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for category details!',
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

// ✅ Animated Waveform (EQ) widget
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
    return oldDelegate.animationValue != animationValue || oldDelegate.color != color;
  }
}
