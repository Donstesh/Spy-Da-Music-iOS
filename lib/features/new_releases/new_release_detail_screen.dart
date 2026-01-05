import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/core/widgets/player/full_screen_player.dart'; // ADD THIS IMPORT
import 'package:spyda_music/core/widgets/player/player_controller.dart';
import '../../core/models/artist_model.dart';
import '../../core/models/new_release_model.dart';
import '../../services/api_service.dart';

enum SortOption { plays, alphabetical, newest, price, dateAdded }

class NewReleaseDetailScreen extends StatefulWidget {
  final NewRelease release;
  final Artist? artist;

  const NewReleaseDetailScreen({
    Key? key,
    required this.release,
    this.artist,
  }) : super(key: key);

  @override
  State<NewReleaseDetailScreen> createState() => _NewReleaseDetailScreenState();
}

class _NewReleaseDetailScreenState extends State<NewReleaseDetailScreen>
    with SingleTickerProviderStateMixin {
  late Artist? _artist;
  bool _artistDataLoaded = false;
  AnimationController? _animationController;
  Animation<double>? _animation;
  SortOption _sortOption = SortOption.newest;

  @override
  void initState() {
    super.initState();
    _artist = widget.artist;

    // Initialize animation controller safely
    _initializeAnimation();

    if (_artist == null && widget.release.artistId != null) {
      _loadArtistData();
    } else {
      _artistDataLoaded = true;
    }
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(_animationController!);
  }

  @override
  void dispose() {
    _animationController?.dispose();
    super.dispose();
  }

  Future<void> _loadArtistData() async {
    try {
      final response = await ApiService().fetchArtistDetail(widget.release.artistId!);
      if (response['code'] == 200 && response['data']?['artist'] != null) {
        setState(() {
          _artist = Artist.fromJson(response['data']!['artist'], music: []);
          _artistDataLoaded = true;
        });
      }
    } catch (e) {
      debugPrint('Error loading artist data: $e');
      setState(() {
        _artistDataLoaded = true;
      });
    }
  }

  String _stripHtmlTags(String htmlText) {
    return htmlText.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ').trim();
  }

  Song _createSong() {
    return Song(
      id: widget.release.id,
      title: widget.release.name,
      artist: _artist?.name ?? widget.release.artistName ?? 'Unknown Artist',
      album: widget.release.albumId,
      image: widget.release.image,
      audioUrl: widget.release.audioFile,
      price: widget.release.price,
      plays: widget.release.plays,
      isExplicit: widget.release.isExplicit,
      isInstrumental: widget.release.isInstrumental,
      isNewRelease: widget.release.isNewRelease,
      producers: widget.release.producers,
      category: widget.release.category,
      isrcCode: widget.release.isrcCode,
      copyright: widget.release.copyright,
      publisher: widget.release.publisher,
      createdAt: widget.release.createdAt?.toIso8601String(),
    );
  }

  void _playSong(BuildContext context) {
    final playerController = Provider.of<PlayerController>(context, listen: false);
    final song = _createSong();

    // Play the song
    playerController.playSong(song);

    // Immediately navigate to full screen player
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FullScreenPlayer(),
        ),
      );
    });
  }

  bool _isCurrentSongPlaying(PlayerController playerController) {
    return playerController.currentSong?.id == widget.release.id &&
        playerController.isPlaying;
  }

  bool _isCurrentSongLoaded(PlayerController playerController) {
    return playerController.currentSong?.id == widget.release.id;
  }

  @override
  Widget build(BuildContext context) {
    if (!_artistDataLoaded) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const SizedBox.shrink(),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 24.w, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          PopupMenuButton<SortOption>(
            icon: Icon(Icons.sort, color: Colors.white, size: 24.w),
            onSelected: (SortOption option) {
              setState(() {
                _sortOption = option;
              });
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
              PopupMenuItem<SortOption>(
                value: SortOption.newest,
                child: Text('Sort by newest', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.plays,
                child: Text('Sort by plays', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.alphabetical,
                child: Text('Sort A-Z', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.price,
                child: Text('Sort by price', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.dateAdded,
                child: Text('Sort by date added', style: TextStyle(fontSize: 14.sp)),
              ),
            ],
          ),
          Consumer<PlayerController>(
            builder: (context, playerController, child) {
              final isLoaded = _isCurrentSongLoaded(playerController);
              final isPlaying = _isCurrentSongPlaying(playerController);

              return isLoaded
                  ? Padding(
                padding: EdgeInsets.only(right: 16.w),
                child: Icon(
                  Icons.music_note,
                  color: isPlaying ? Colors.red : Colors.white,
                  size: 24.w,
                ),
              )
                  : const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Consumer<PlayerController>(
                    builder: (context, playerController, child) {
                      final isPlaying = _isCurrentSongPlaying(playerController);
                      final isLoaded = _isCurrentSongLoaded(playerController);

                      return Center(
                        child: Stack(
                          children: [
                            // Square container for 1:1 aspect ratio WITH PERMANENT BORDER
                            Container(
                              width: 280.w,
                              height: 280.w,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: Colors.red[700]!, // ALWAYS GREY BORDER
                                  width: 2.w,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12.r),
                                child: CachedNetworkImage(
                                  imageUrl: widget.release.image,
                                  width: 280.w,
                                  height: 280.w,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    width: 280.w,
                                    height: 280.w,
                                    color: Colors.grey[800],
                                    child: Icon(Icons.music_note, color: Colors.white, size: 48.w),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    width: 280.w,
                                    height: 280.w,
                                    color: Colors.grey[800],
                                    child: Icon(Icons.error, color: Colors.white, size: 48.w),
                                  ),
                                ),
                              ),
                            ),
                            if (isPlaying && _animation != null)
                              Container(
                                width: 280.w,
                                height: 280.w,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12.r),
                                  color: Colors.black54,
                                ),
                                child: Center(
                                  child: AnimatedBuilder(
                                    animation: _animation!,
                                    builder: (context, child) {
                                      return CustomPaint(
                                        size: Size(80.w, 80.h),
                                        painter: WaveformPainter(
                                          animationValue: _animation!.value,
                                          color: Colors.red,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            if (isLoaded && !isPlaying)
                              Container(
                                width: 280.w,
                                height: 280.w,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12.r),
                                  color: Colors.black54,
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.music_note,
                                    color: Colors.white,
                                    size: 60.w,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 24.h),

                  Consumer<PlayerController>(
                    builder: (context, playerController, child) {
                      final isPlaying = _isCurrentSongPlaying(playerController);
                      final isLoaded = _isCurrentSongLoaded(playerController);

                      return Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isPlaying)
                              Icon(
                                Icons.play_arrow,
                                color: Colors.red,
                                size: 24.w,
                              ),
                            if (isLoaded && !isPlaying)
                              Icon(
                                Icons.music_note,
                                color: Colors.white,
                                size: 24.w,
                              ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                widget.release.name,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 8.h),

                  if (_artist != null || widget.release.artistName != null)
                    Center(
                      child: Text(
                        _artist?.name ?? widget.release.artistName ?? '',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 18.sp,
                        ),
                      ),
                    ),

                  SizedBox(height: 24.h),

                  Consumer<PlayerController>(
                    builder: (context, playerController, child) {
                      final isPlaying = _isCurrentSongPlaying(playerController);

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.play_arrow, size: 16.w, color: Colors.lightGreenAccent),
                          SizedBox(width: 4.w),
                          Text(
                            '${widget.release.plays} plays',
                            style: TextStyle(color: Colors.lightGreenAccent, fontSize: 14.sp),
                          ),
                          SizedBox(width: 16.w),

                          if (isPlaying)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.volume_up, size: 12.w, color: Colors.white),
                                  SizedBox(width: 4.w),
                                  Text(
                                    'NOW PLAYING',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          if (isPlaying) SizedBox(width: 8.w),

                          if (widget.release.isNewRelease)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                'NEW RELEASE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (widget.release.isExplicit) SizedBox(width: 8.w),
                          if (widget.release.isExplicit)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                'EXPLICIT',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (widget.release.isInstrumental) SizedBox(width: 8.w),
                          if (widget.release.isInstrumental)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.purpleAccent,
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                'INSTRUMENTAL',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),

                  SizedBox(height: 32.h),

                  Consumer<PlayerController>(
                    builder: (context, playerController, child) {
                      final isPlaying = _isCurrentSongPlaying(playerController);
                      final isLoaded = _isCurrentSongLoaded(playerController);
                      final isLoading = playerController.isLoading &&
                          playerController.currentSong?.id == widget.release.id;

                      return ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(double.infinity, 55.h),
                          backgroundColor: isPlaying ? Colors.grey[800] : Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                            side: isPlaying
                                ? const BorderSide(color: Colors.red, width: 2.0)
                                : BorderSide.none,
                          ),
                        ),
                        icon: isLoading
                            ? SizedBox(
                          width: 24.w,
                          height: 24.h,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                            : Icon(
                          isPlaying ? Icons.pause : Icons.play_arrow,
                          size: 28.w,
                        ),
                        label: Text(
                          isLoading
                              ? 'LOADING...'
                              : isPlaying
                              ? 'PAUSE TRACK'
                              : 'PLAY TRACK',
                          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                        ),
                        onPressed: isLoading
                            ? null
                            : () async {
                          if (isPlaying) {
                            playerController.pause();
                          } else if (isLoaded) {
                            playerController.play();
                            // Navigate to full screen when resuming playback
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const FullScreenPlayer(),
                              ),
                            );
                          } else {
                            // Play the song and navigate to full screen
                            _playSong(context);
                          }
                        },
                      );
                    },
                  ),
                  SizedBox(height: 12.h),

                  if (widget.release.audioDownload != null && widget.release.audioDownload!.isNotEmpty)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(double.infinity, 55.h),
                        backgroundColor: Colors.grey[800],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      icon: Icon(Icons.download, size: 24.w),
                      label: Text(
                        'DOWNLOAD FULL TRACK',
                        style: TextStyle(fontSize: 16.sp),
                      ),
                      onPressed: () {
                        // Download logic
                      },
                    ),

                  SizedBox(height: 32.h),

                  Consumer<PlayerController>(
                    builder: (context, playerController, child) {
                      return _buildDetailsSection(playerController);
                    },
                  ),

                  if (widget.release.description != null && widget.release.description!.isNotEmpty)
                    _buildDescriptionSection(),

                  if (widget.release.producers.isNotEmpty) _buildProducersSection(),

                  SizedBox(height: 40.h),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsSection(PlayerController playerController) {
    final isPlaying = _isCurrentSongPlaying(playerController);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Track Details',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16.h),

        if (isPlaying) _buildDetailRow('Status', 'Currently Playing', isHighlighted: true),

        _buildDetailRow('Price', '£${widget.release.price.toStringAsFixed(2)}'),
        if (widget.release.category != null) _buildDetailRow('Genre', widget.release.category!),
        if (widget.release.copyright != null) _buildDetailRow('Copyright', widget.release.copyright!),
        if (widget.release.publisher != null) _buildDetailRow('Publisher', widget.release.publisher!),
        if (widget.release.createdAt != null)
          _buildDetailRow(
            'Release Date',
            '${widget.release.createdAt!.day}/${widget.release.createdAt!.month}/${widget.release.createdAt!.year}',
          ),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    final plainText = _stripHtmlTags(widget.release.description!);
    if (plainText.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: 24.h),
      child: ExpansionTile(
        title: Text(
          'Description',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Text(
              plainText,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16.sp,
                height: 1.5,
              ),
              textAlign: TextAlign.justify,
            ),
          ),
        ],
        tilePadding: EdgeInsets.zero,
        initiallyExpanded: false,
        iconColor: Colors.white,
        collapsedIconColor: Colors.white,
        backgroundColor: Colors.transparent,
        collapsedBackgroundColor: Colors.transparent,
      ),
    );
  }

  Widget _buildProducersSection() {
    return Padding(
      padding: EdgeInsets.only(top: 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Producers',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: widget.release.producers.map((producer) {
              return Chip(
                label: Text(
                  producer,
                  style: TextStyle(color: Colors.white, fontSize: 14.sp),
                ),
                backgroundColor: Colors.grey[800],
                side: BorderSide.none,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isHighlighted = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120.w,
            child: Text(
              '$label:',
              style: TextStyle(
                color: isHighlighted ? Colors.green : Colors.white70,
                fontSize: 16.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isHighlighted ? Colors.green : Colors.white,
                fontSize: 16.sp,
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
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