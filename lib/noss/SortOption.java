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

class _ArtistDetailScreenState extends State<ArtistDetailScreen>
    with SingleTickerProviderStateMixin {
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
                ?.map((p) => p['name']?.toString() ?? '')
                .where((n) => n.isNotEmpty)
                .toList() ??
            [];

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
          category: track['category']?['name']?.toString(),
          createdAt: track['created_at']?.toString(),
        );
      }).toList();

      return Artist.fromJson(artistData, music: songs);
    } catch (e) {
      await Future.delayed(const Duration(seconds: 1));
      return _fetchArtistWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() => _artistFuture = _fetchArtistWithRetry());
  }

  void _toggleView() => setState(() => _isGridView = !_isGridView);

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
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$artistName • Biography',
                        style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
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
                  margin: EdgeInsets.all(16.w),
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      plainText,
                      style: TextStyle(color: Colors.grey[300], fontSize: 14.sp, height: 1.5),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: FutureBuilder<Artist>(
          future: _artistFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator(color: Colors.red));
            }

            final artist = snapshot.data!;
            final biographyHtml = (artist.biography ?? '').toString();
            final hasBiography = _stripHtmlTags(biographyHtml).trim().isNotEmpty;

            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.red, width: 1.2),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 48.w,
                              backgroundColor: Colors.grey[800],
                              backgroundImage: CachedNetworkImageProvider(artist.image ?? ''),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Text(
                                artist.name,
                                style: TextStyle(color: Colors.white, fontSize: 22.sp, fontWeight: FontWeight.bold),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),

                      /// ✅ BUTTONS — VIEW BIOGRAPHY FIRST, MUSIC VIDEOS SECOND
                      if (hasBiography) ...[
                        SizedBox(height: 14.h),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.red),
                                  padding: EdgeInsets.symmetric(vertical: 12.h),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                ),
                                onPressed: () => _showBiographyModal(artist.name, biographyHtml),
                                child: Text(
                                  'View Biography',
                                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.red),
                                  padding: EdgeInsets.symmetric(vertical: 12.h),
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
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const Spacer(),
                const MiniPlayer(),
              ],
            );
          },
        ),
      ),
    );
  }
}
