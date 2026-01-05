import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../core/models/artist_model.dart';
import '../../core/models/song_model.dart';
import '../../core/widgets/player/full_screen_player.dart';
import '../../core/widgets/player/player_controller.dart';
import '../../core/widgets/player/mini_player.dart';
import '../../services/api_service.dart';

enum SortOption { plays, alphabetical, newest, price, dateAdded }

class ArtistDetailScreen extends StatefulWidget {
  final String artistSlug;

  const ArtistDetailScreen({Key? key, required this.artistSlug}) : super(key: key);

  @override
  State<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends State<ArtistDetailScreen> with SingleTickerProviderStateMixin {
  late Future<Artist> _artistFuture;
  SortOption _sortOption = SortOption.newest;
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    _artistFuture = _fetchArtistWithRetry();
  }

  Future<Artist> _fetchArtistWithRetry() async {
    try {
      final response = await ApiService().fetchArtistDetail(widget.artistSlug);

      final artistData = response['data']?['artist'] ?? {};
      final musicData = response['data']?['music']?['data'] ?? [];

      final songs = musicData.map<Song>((track) {
        final producers = (track['producers'] as List<dynamic>?)
            ?.map((producer) => producer['name']?.toString() ?? '')
            .where((name) => name.isNotEmpty)
            .toList() ??
            [];

        final category = track['category']?['name']?.toString() ?? '';
        final dateAdded = track['created_at']?.toString() ?? '';

        return Song(
          id: track['id']?.toString() ?? '',
          title: track['name'] ?? 'Unknown Track',
          artist: (track['artist'] is Map ? track['artist']['name'] : null) ?? 'Unknown Artist',
          album: track['album'] is Map ? track['album']['name'] : null,
          image: track['image'] ?? '',
          audioUrl: track['audio_file'] ?? '',
          price: (track['price'] as num?)?.toDouble() ?? 0.0,
          plays: int.tryParse(track['plays']?.toString() ?? '0') ?? 0,
          isExplicit: track['is_explicit'] == 1,
          isInstrumental: track['is_instrument'] == 1,
          isNewRelease: track['is_new_release'] == 1,
          producers: producers,
          category: category,
          createdAt: dateAdded,
        );
      }).toList();

      return Artist.fromJson(artistData, music: songs);
    } catch (e) {
      debugPrint('Error in _fetchArtistWithRetry: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchArtistWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _artistFuture = _fetchArtistWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  // ✅ NEW: EQ icon handler (same idea as Producers tab)
  void _openEq(PlayerController player) {
    if (player.currentSong == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No track loaded')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FullScreenPlayer()),
    );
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
          final aDate = a.createdAt;
          final bDate = b.createdAt;

          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;

          return bDate.compareTo(aDate);
      }
    });

    return sortedSongs;
  }

  void _playSong(BuildContext context, List<Song> playlist, int index) {
    final player = Provider.of<PlayerController>(context, listen: false);
    final song = playlist[index];

    if (player.isSongPlaying(song)) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const FullScreenPlayer()));
    } else if (player.isCurrentSong(song) && !player.isPlaying) {
      player.play().then((_) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const FullScreenPlayer()));
      });
    } else {
      player.playPlaylist(playlist, startIndex: index);
      Navigator.push(context, MaterialPageRoute(builder: (context) => const FullScreenPlayer()));
    }
  }

  bool _isSongPlaying(PlayerController player, Song song) {
    return player.currentSong?.id == song.id && player.isPlaying;
  }

  bool _isSongLoaded(PlayerController player, Song song) {
    return player.currentSong?.id == song.id;
  }

  String _getArtistImageUrl(Artist artist) {
    try {
      final dynamic a = artist;
      final val = (a.image ?? '').toString();
      if (val.isNotEmpty) return val;
    } catch (_) {}

    try {
      final dynamic a = artist;
      final val = (a.profileImage ?? '').toString();
      if (val.isNotEmpty) return val;
    } catch (_) {}

    try {
      final dynamic a = artist;
      final val = (a.avatar ?? '').toString();
      if (val.isNotEmpty) return val;
    } catch (_) {}

    try {
      final dynamic a = artist;
      final val = (a.photo ?? '').toString();
      if (val.isNotEmpty) return val;
    } catch (_) {}

    return '';
  }

  String _stripHtmlTags(String htmlText) {
    return htmlText.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
  }

  void _showBiographyModal(String artistName, String biographyHtml) {
    final plainText = _stripHtmlTags(biographyHtml).trim();
    if (plainText.isEmpty) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
      ),
      builder: (context) {
        final height = MediaQuery.of(context).size.height * 0.75;
        return SizedBox(
          height: height,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$artistName • Biography',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: Colors.white, size: 20.w),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      plainText,
                      style: TextStyle(
                        color: Colors.grey[300],
                        fontSize: 14.sp,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.justify,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
                strokeWidth: 3,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Loading Artist...',
              style: TextStyle(color: Colors.grey[400], fontSize: 16.sp, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();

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
                    child: FutureBuilder<Artist>(
                      future: _artistFuture,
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
                          'Artist',
                          style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),

                  // ✅ NEW: EQ icon (same spot as Producers tab)
                  IconButton(
                    icon: Icon(
                      Icons.graphic_eq,
                      color: player.currentSong == null ? Colors.white54 : Colors.white,
                      size: 20.w,
                    ),
                    onPressed: () => _openEq(player),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Now Playing / EQ',
                  ),

                  SizedBox(width: 8.w),

                  PopupMenuButton<SortOption>(
                    icon: Icon(Icons.sort, color: Colors.white, size: 20.w),
                    onSelected: (SortOption option) {
                      setState(() => _sortOption = option);
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
                      PopupMenuItem(value: SortOption.plays, child: Text('Sort by plays', style: TextStyle(fontSize: 14.sp))),
                      PopupMenuItem(value: SortOption.alphabetical, child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp))),
                      PopupMenuItem(value: SortOption.newest, child: Text('Newest First', style: TextStyle(fontSize: 14.sp))),
                      PopupMenuItem(value: SortOption.price, child: Text('Price (Low to High)', style: TextStyle(fontSize: 14.sp))),
                      PopupMenuItem(value: SortOption.dateAdded, child: Text('Date Added', style: TextStyle(fontSize: 14.sp))),
                    ],
                  ),
                  SizedBox(width: 8.w),
                  IconButton(
                    icon: Icon(_isGridView ? Icons.list : Icons.grid_view, color: Colors.white, size: 20.w),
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
                child: FutureBuilder<Artist>(
                  future: _artistFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingScreen();
                    }
                    if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error);
                    }
                    if (!snapshot.hasData) {
                      return _buildEmptyState();
                    }

                    final artist = snapshot.data!;
                    final sortedSongs = _sortSongs(artist.music, _sortOption);

                    return Column(
                      children: [
                        _buildArtistInfoSection(artist),
                        SizedBox(height: 8.h),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'All Songs (${sortedSongs.length})',
                                style: TextStyle(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.bold),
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
                        const MiniPlayer(),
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

  // ✅ View Biography before Music Videos
  Widget _buildArtistInfoSection(Artist artist) {
    final imageUrl = _getArtistImageUrl(artist);
    final biographyHtml = (artist.biography ?? '').toString();
    final hasBiography = _stripHtmlTags(biographyHtml).trim().isNotEmpty;
    final recordLabel = (artist.copyright ?? '').toString().trim();
    final imageSize = 96.w;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 1.2),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: imageSize,
                        height: imageSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey[800],
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.45),
                              blurRadius: 10.r,
                              offset: Offset(0, 5.h),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Icon(
                              Icons.person,
                              color: Colors.grey[500],
                              size: imageSize * 0.45,
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.person,
                              color: Colors.grey[500],
                              size: imageSize * 0.45,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Text(
                          artist.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22.sp,
                            fontWeight: FontWeight.bold,
                            height: 1.15,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (recordLabel.isNotEmpty) ...[
                    SizedBox(height: 12.h),
                    Center(
                      child: Text(
                        recordLabel,
                        style: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (hasBiography) ...[
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.red),
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      onPressed: () => _showBiographyModal(artist.name, biographyHtml),
                      child: Text(
                        'View Biography',
                        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.red),
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Music Videos feature coming soon')),
                        );
                      },
                      child: Text(
                        'Music Videos',
                        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ===== SONG GRID/LIST/ITEMS (unchanged) =====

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
                    child: Icon(Icons.music_note, color: Colors.grey[600], size: isTablet ? 40.w : 32.w),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: Icon(Icons.error, color: Colors.grey[600], size: isTablet ? 40.w : 32.w),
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
            if (isPlaying)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.6),
                  child: Center(
                    child: AnimatedWaveform(color: Colors.red, size: isTablet ? 50.w : 40.w),
                  ),
                ),
              ),
            if (isLoaded && !isPlaying)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.4),
                  child: Center(
                    child: Icon(Icons.music_note, color: Colors.white, size: isTablet ? 50.w : 40.w),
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
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (song.isNewRelease)
                              Container(
                                margin: EdgeInsets.only(left: 4.w),
                                padding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 8.w : 6.w,
                                  vertical: isTablet ? 6.h : 5.h,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [Colors.green.shade600, Colors.green.shade400]),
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
                                margin: EdgeInsets.only(left: 4.w),
                                padding: EdgeInsets.symmetric(
                                  horizontal: isTablet ? 8.w : 6.w,
                                  vertical: isTablet ? 6.h : 5.h,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [Colors.purple.shade600, Colors.purpleAccent]),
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (isPlaying) Icon(Icons.play_arrow, color: Colors.red, size: isTablet ? 16.w : 14.w),
                            if (isLoaded && !isPlaying) Icon(Icons.music_note, color: Colors.white, size: isTablet ? 16.w : 14.w),
                            if (isPlaying || (isLoaded && !isPlaying)) SizedBox(width: isTablet ? 8.w : 6.w),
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
                        if (song.category != null && song.category!.isNotEmpty)
                          Text(
                            'Genre: ${song.category!}',
                            style: TextStyle(
                              color: Colors.grey[300],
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
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _playSong(context, songs, index),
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
      height: 140.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 6.r, spreadRadius: 1.r, offset: Offset(0, 3.h)),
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
                placeholder: (context, url) => Container(
                  color: Colors.grey[800],
                  child: Center(child: Icon(Icons.music_note, color: Colors.grey[600], size: 40.w)),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[800],
                  child: Center(child: Icon(Icons.error, color: Colors.grey[600], size: 40.w)),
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
            if (isPlaying)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.6),
                  child: Center(child: AnimatedWaveform(color: Colors.red, size: 30.w)),
                ),
              ),
            if (isLoaded && !isPlaying)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.4),
                  child: Center(child: Icon(Icons.music_note, color: Colors.white, size: 40.w)),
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
                            if (isPlaying) Icon(Icons.play_arrow, color: Colors.red, size: 16.w),
                            if (isLoaded && !isPlaying) Icon(Icons.music_note, color: Colors.white, size: 16.w),
                            if (isPlaying || (isLoaded && !isPlaying)) SizedBox(width: 6.w),
                            Expanded(
                              child: Text(
                                song.title,
                                style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        if (song.category != null && song.category!.isNotEmpty)
                          Text(
                            'Genre: ${song.category!}',
                            style: TextStyle(color: Colors.grey[300], fontSize: 12.sp, fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        SizedBox(height: 4.h),
                        Row(
                          children: [
                            Icon(Icons.play_arrow, size: 14.w, color: Colors.lightGreenAccent),
                            SizedBox(width: 4.w),
                            Text('${song.plays} plays', style: TextStyle(color: Colors.lightGreenAccent, fontSize: 12.sp)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _playSong(context, songs, index),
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
                'Failed to Load Artist',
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
                'No Artist Available',
                style: TextStyle(color: Colors.white, fontSize: 20.sp, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'Check back soon for artist information!',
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

// ✅ Animated Waveform Widget
class AnimatedWaveform extends StatefulWidget {
  final Color color;
  final double size;

  const AnimatedWaveform({
    Key? key,
    required this.color,
    required this.size,
  }) : super(key: key);

  @override
  State<AnimatedWaveform> createState() => _AnimatedWaveformState();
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
          painter: WaveformPainter(animationValue: _animation.value, color: widget.color),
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
        Rect.fromPoints(Offset(x, top), Offset(x + barWidth, bottom)),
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