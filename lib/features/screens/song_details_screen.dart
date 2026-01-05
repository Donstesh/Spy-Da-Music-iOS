import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/models/song_model.dart';
import '../../core/widgets/player/mini_player.dart';
import '../../core/widgets/player/player_controller.dart';
import '../../services/api_service.dart';

class SongDetailScreen extends StatefulWidget {
  final int songId;

  const SongDetailScreen({Key? key, required this.songId}) : super(key: key);

  @override
  State<SongDetailScreen> createState() => _SongDetailScreenState();
}

class _SongDetailScreenState extends State<SongDetailScreen> with SingleTickerProviderStateMixin {
  late Future<Map<String, dynamic>> _songFuture;
  final ApiService _apiService = ApiService();
  AnimationController? _animationController;
  Animation<double>? _animation;

  @override
  void initState() {
    super.initState();
    _songFuture = _fetchSongDetails();
    _initializeAnimation();
  }

  @override
  void dispose() {
    _animationController?.dispose();
    super.dispose();
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(_animationController!);
  }

  Future<Map<String, dynamic>> _fetchSongDetails() async {
    try {
      final data = await _apiService.fetchSongDetails(widget.songId);
      return data;
    } catch (e) {
      debugPrint('Error fetching song details: $e');
      rethrow;
    }
  }

  String _stripHtmlTags(String htmlText) {
    return htmlText.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ').trim();
  }

  String _formatDateUK(String? dateString) {
    if (dateString == null || dateString.isEmpty) return 'N/A';

    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (e) {
      debugPrint('Error formatting date: $e');
      return dateString;
    }
  }

  DateTime? _parseDateTime(dynamic dateData) {
    if (dateData == null) return null;
    if (dateData is DateTime) return dateData;
    if (dateData is String) {
      try {
        return DateTime.parse(dateData);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  void _playSong(BuildContext context, Map<String, dynamic> songData) {
    final artist = songData['artist'];
    final song = Song(
      id: songData['id'].toString(),
      title: songData['name'],
      artist: artist?['name'] ?? 'Unknown Artist',
      album: songData['album']?['name'],
      image: songData['image'],
      audioUrl: songData['audio_file'],
      price: (songData['price'] as num?)?.toDouble() ?? 0.0,
      plays: int.tryParse(songData['plays']?.toString() ?? '0') ?? 0,
      isExplicit: songData['is_explicit'] == 1,
      isInstrumental: songData['is_instrument'] == 1,
      isNewRelease: songData['is_new_release'] == 1,
      producers: _parseProducers(songData['producers']),
      category: songData['category'] is Map ? songData['category']['name'] : null,
      copyright: songData['copyright'] is Map ? songData['copyright']['name'] : null,
      publisher: songData['publisher'] is Map ? songData['publisher']['name'] : null,
    );
    Provider.of<PlayerController>(context, listen: false).playSong(song);
  }

  List<String> _parseProducers(dynamic producersData) {
    if (producersData == null) return [];

    if (producersData is List) {
      return producersData.map<String>((producer) {
        if (producer is Map) {
          return producer['name']?.toString() ?? '';
        }
        return producer.toString();
      }).where((name) => name.isNotEmpty).toList();
    }

    return [];
  }

  bool _isCurrentSongPlaying(PlayerController playerController, String songId) {
    return playerController.currentSong?.id == songId && playerController.isPlaying;
  }

  bool _isCurrentSongLoaded(PlayerController playerController, String songId) {
    return playerController.currentSong?.id == songId;
  }

  @override
  Widget build(BuildContext context) {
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
          Consumer<PlayerController>(
            builder: (context, playerController, child) {
              final songId = widget.songId.toString();
              final isLoaded = _isCurrentSongLoaded(playerController, songId);
              final isPlaying = _isCurrentSongPlaying(playerController, songId);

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
      body: FutureBuilder<Map<String, dynamic>>(
        future: _songFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Colors.black,
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return Scaffold(
              backgroundColor: Colors.black,
              body: Center(
                child: Text(
                  'Error loading song details: ${snapshot.error}',
                  style: TextStyle(color: Colors.white, fontSize: 16.sp),
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Scaffold(
              backgroundColor: Colors.black,
              body: Center(
                child: Text(
                  'No song details available',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            );
          }

          final songData = snapshot.data!['data']['music'];
          final artist = songData['artist'];
          final songId = songData['id'].toString();
          final isExplicit = songData['is_explicit'] == 1;
          final isInstrumental = songData['is_instrument'] == 1;
          final isNewRelease = songData['is_new_release'] == 1;
          final plays = int.tryParse(songData['plays']?.toString() ?? '0') ?? 0;
          final price = (songData['price'] as num?)?.toDouble() ?? 0.0;
          final category = songData['category'] is Map ? songData['category']['name'] : null;
          final copyright = songData['copyright'] is Map ? songData['copyright']['name'] : null;
          final publisher = songData['publisher'] is Map ? songData['publisher']['name'] : null;
          final copyrightDate = _parseDateTime(songData['copyright_date']);
          final publisherDate = _parseDateTime(songData['publisher_date']);
          final createdAt = _parseDateTime(songData['created_at']);
          final producers = _parseProducers(songData['producers']);
          final description = songData['description'] != null
              ? _stripHtmlTags(songData['description'])
              : null;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Consumer<PlayerController>(
                        builder: (context, playerController, child) {
                          final isPlaying = _isCurrentSongPlaying(playerController, songId);
                          final isLoaded = _isCurrentSongLoaded(playerController, songId);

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
                                      imageUrl: songData['image'],
                                      width: 280.w,
                                      height: 280.w,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        width: 280.w,
                                        height: 280.w,
                                        color: Colors.grey[800],
                                        child: Icon(
                                          Icons.music_note,
                                          color: Colors.white,
                                          size: 48.w,
                                        ),
                                      ),
                                      errorWidget: (context, url, error) => Container(
                                        width: 280.w,
                                        height: 280.w,
                                        color: Colors.grey[800],
                                        child: Icon(
                                          Icons.error,
                                          color: Colors.white,
                                          size: 48.w,
                                        ),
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
                          final isPlaying = _isCurrentSongPlaying(playerController, songId);
                          final isLoaded = _isCurrentSongLoaded(playerController, songId);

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
                                    songData['name'],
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

                      if (artist != null)
                        Center(
                          child: Text(
                            artist['name'] ?? '',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 18.sp,
                            ),
                          ),
                        ),

                      SizedBox(height: 24.h),

                      Consumer<PlayerController>(
                        builder: (context, playerController, child) {
                          final isPlaying = _isCurrentSongPlaying(playerController, songId);

                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.play_arrow,
                                size: 16.w,
                                color: Colors.lightGreenAccent,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                '$plays plays',
                                style: TextStyle(
                                  color: Colors.lightGreenAccent,
                                  fontSize: 14.sp,
                                ),
                              ),
                              SizedBox(width: 16.w),

                              // Now Playing Badge
                              if (isPlaying)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(4.r),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.volume_up,
                                        size: 12.w,
                                        color: Colors.white,
                                      ),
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

                              if (isPlaying && isNewRelease) SizedBox(width: 8.w),

                              if (isNewRelease)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 4.h,
                                  ),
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
                              if (isExplicit) ...[
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 4.h,
                                  ),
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
                              ],
                              if (isInstrumental) ...[
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 4.h,
                                  ),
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
                            ],
                          );
                        },
                      ),

                      SizedBox(height: 32.h),

                      Consumer<PlayerController>(
                        builder: (context, playerController, child) {
                          final isPlaying = _isCurrentSongPlaying(playerController, songId);
                          final isLoaded = _isCurrentSongLoaded(playerController, songId);
                          final isLoading = playerController.isLoading &&
                              playerController.currentSong?.id == songId;

                          return ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: Size(double.infinity, 55.h),
                              backgroundColor: isPlaying ? Colors.grey[800] : Colors.red,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                                side: isPlaying
                                    ? BorderSide(color: Colors.red, width: 2.0.w)
                                    : BorderSide.none,
                              ),
                            ),
                            icon: isLoading
                                ? SizedBox(
                              width: 24.w,
                              height: 24.h,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.w,
                                valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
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
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: isLoading
                                ? null
                                : () {
                              if (isPlaying) {
                                playerController.pause();
                              } else if (isLoaded) {
                                playerController.play();
                              } else {
                                _playSong(context, songData);
                              }
                            },
                          );
                        },
                      ),
                      SizedBox(height: 12.h),

                      if (songData['audio_download'] != null &&
                          songData['audio_download'].toString().isNotEmpty)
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
                          return _buildDetailsSection(
                            playerController: playerController,
                            songId: songId,
                            price: price,
                            category: category,
                            copyright: copyright,
                            publisher: publisher,
                            copyrightDate: copyrightDate,
                            createdAt: createdAt,
                          );
                        },
                      ),

                      if (description != null && description.isNotEmpty)
                        _buildDescriptionSection(description),

                      if (producers.isNotEmpty) _buildProducersSection(producers),

                      SizedBox(height: 40.h),
                    ],
                  ),
                ),
              ),
              const MiniPlayer(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailsSection({
    required PlayerController playerController,
    required String songId,
    required double price,
    required String? category,
    required String? copyright,
    required String? publisher,
    required DateTime? copyrightDate,
    required DateTime? createdAt,
  }) {
    final isPlaying = _isCurrentSongPlaying(playerController, songId);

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

        if (isPlaying)
          _buildDetailRow('Status', 'Currently Playing', isHighlighted: true),

        _buildDetailRow('Price', '£${price.toStringAsFixed(2)}'),
        if (category != null) _buildDetailRow('Genre', category),
        if (copyright != null) _buildDetailRow('Copyright', copyright),
        if (publisher != null) _buildDetailRow('Publisher', publisher),
        if (createdAt != null)
          _buildDetailRow(
            'Release Date',
            '${createdAt.day}/${createdAt.month}/${createdAt.year}',
          ),
      ],
    );
  }

  Widget _buildDescriptionSection(String description) {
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
              description,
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

  Widget _buildProducersSection(List<String> producers) {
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
            children: producers.map((producer) {
              return Chip(
                label: Text(
                  producer,
                  style: TextStyle(color: Colors.white, fontSize: 12.sp),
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