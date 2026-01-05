import 'dart:async';
import 'dart:io';
import 'dart:ui'; // ✅ for ImageFilter.blur

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../features/downloads/downloads_screen.dart';
import '../../../providers/download_provider.dart';
import '../../../services/api_service.dart';
import '../../../services/song_payment_service.dart';
import '../../models/playlist_model.dart';
import '../../models/song_model.dart';
import 'player_controller.dart';

class FullScreenPlayer extends StatelessWidget {
  const FullScreenPlayer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // ✅ IMPORTANT: do NOT rebuild the whole screen on every notifyListeners()
    // We'll selectively rebuild only the bits that need it (icons/overlays).
    final player = Provider.of<PlayerController>(context, listen: false);

    return Consumer<PlayerController>(
      builder: (context, p, _) {
        final song = p.currentSong;

        if (song == null) {
          return Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SpinKitCircle(color: Colors.red, size: 50.0),
                  SizedBox(height: 20.h),
                  Text(
                    'Loading Music Player',
                    style: GoogleFonts.roboto(color: Colors.white, fontSize: 18.sp),
                  ),
                ],
              ),
            ),
          );
        }

        final screenHeight = MediaQuery.of(context).size.height;
        final isSmallScreen = screenHeight < 700;

        // ✅ Dynamic artwork sizing (responsive to all screens)
        final albumArtSize =
        (MediaQuery.of(context).size.width * 0.75).clamp(280.0, 420.0);

        final titleFontSize = isSmallScreen ? 20.0.sp : 24.0.sp;
        final artistFontSize = isSmallScreen ? 14.0.sp : 16.0.sp;
        final albumFontSize = isSmallScreen ? 12.0.sp : 14.0.sp;
        final mainControlsSize = isSmallScreen ? 50.0.w : 60.0.w;
        final secondaryControlsSize = isSmallScreen ? 35.0.w : 40.0.w;
        final smallIconSize = isSmallScreen ? 24.0.w : 28.0.w;

        final verticalSpacing = isSmallScreen ? 12.0.h : 18.0.h;
        final afterArtworkSpacing = verticalSpacing + (isSmallScreen ? 10.h : 12.h);

        // ✅ Background artwork (same source as album art: local or network)
        final imagePath = p.getImageForSong(song);
        final isLocalFile = imagePath.startsWith('/');

        final bgWidget = isLocalFile
            ? Image.file(
          File(imagePath),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(color: Colors.black);
          },
        )
            : SafeCachedNetworkImage(
          imageUrl: imagePath,
          fit: BoxFit.cover,
        );

        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 22.w),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.more_vert, color: Colors.white, size: 24.w),
                onPressed: () => _showMoreOptions(context, p),
              ),
            ],
          ),
          body: Stack(
            children: [
              // ✅ Background image
              Positioned.fill(child: bgWidget),

              // ✅ Blur + dark overlay (background only)
              Positioned.fill(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    color: Colors.black.withOpacity(0.88),
                  ),
                ),
              ),

              // ✅ Foreground layout
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final content = Padding(
                      padding: EdgeInsets.fromLTRB(
                        isSmallScreen ? 12.0.w : 20.0.w,
                        6.0.h,
                        isSmallScreen ? 12.0.w : 20.0.w,
                        isSmallScreen ? 10.0.h : 16.0.h,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // =========================
                          // ROW 1: ARTWORK
                          // =========================
                          Center(
                            child: SizedBox(
                              width: albumArtSize.toDouble(),
                              height: albumArtSize.toDouble(),
                              child: Hero(
                                tag: 'albumArt-${song.id}',
                                child: Stack(
                                  fit: StackFit.expand,
                                  clipBehavior: Clip.none,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(15.r),
                                      child: _buildAlbumArt(p, song),
                                    ),

                                    // ✅ OUTWARD pulse overlay (only when playing and not loading)
                                    IgnorePointer(
                                      child: PulsingBorder(
                                        enabled: p.isPlaying &&
                                            !p.isInitialLoad &&
                                            !p.isLoading,
                                        borderRadius: 15,
                                        child: const SizedBox.expand(),
                                      ),
                                    ),

                                    // ✅ Loader overlay
                                    if (p.isLoading || p.isInitialLoad)
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.45),
                                          borderRadius: BorderRadius.circular(15.r),
                                        ),
                                        child: Center(
                                          child: TimedLoader(
                                            color: Colors.red,
                                            size: 50.0.w,
                                          ),
                                        ),
                                      ),

                                    // ✅ Equalizer overlay when playing (but not while loading)
                                    if (p.isPlaying && !p.isLoading && !p.isInitialLoad)
                                      Center(
                                        child: AnimatedWaveform(
                                          color: Colors.red,
                                          size: albumArtSize.toDouble() * 0.38,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: afterArtworkSpacing),

                          // =========================
                          // ROW 2: SONG / ARTIST INFO
                          // =========================
                          _buildSongInfo(
                            song,
                            titleFontSize,
                            artistFontSize,
                            albumFontSize,
                            isSmallScreen,
                          ),

                          SizedBox(height: verticalSpacing),

                          // =========================
                          // OPTIONAL: BADGES ROW
                          // =========================
                          if (song.isInstrumental || song.isExplicit || song.isNewRelease)
                            Padding(
                              padding: EdgeInsets.only(bottom: verticalSpacing),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (song.isInstrumental)
                                    Container(
                                      margin: EdgeInsets.only(right: 8.w),
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12.w, vertical: 6.h),
                                      decoration: BoxDecoration(
                                        color: Colors.purpleAccent,
                                        borderRadius: BorderRadius.circular(8.r),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.music_note,
                                              size: 14.w, color: Colors.white),
                                          SizedBox(width: 4.w),
                                          Text(
                                            'INSTRUMENTAL',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (song.isExplicit)
                                    Container(
                                      margin: EdgeInsets.only(right: 8.w),
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12.w, vertical: 6.h),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius: BorderRadius.circular(8.r),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.warning,
                                              size: 14.w, color: Colors.white),
                                          SizedBox(width: 4.w),
                                          Text(
                                            'EXPLICIT',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (song.isNewRelease)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12.w, vertical: 6.h),
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        borderRadius: BorderRadius.circular(8.r),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.new_releases,
                                              size: 14.w, color: Colors.white),
                                          SizedBox(width: 4.w),
                                          Text(
                                            'NEW RELEASE',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),

                          // =========================
                          // ROW 3: PROGRESS BAR (seek disabled until duration available)
                          // =========================
                          _buildProgressBar(p, isSmallScreen),

                          SizedBox(height: verticalSpacing),

                          // =========================
                          // ROW 4: MAIN CONTROLS (prev/next disabled while loading)
                          // =========================
                          _buildMainControls(
                            p,
                            mainControlsSize,
                            secondaryControlsSize,
                          ),

                          SizedBox(height: verticalSpacing),

                          // =========================
                          // ROW 5: SECONDARY CONTROLS
                          // =========================
                          _buildSecondaryControls(
                            p,
                            smallIconSize,
                            song,
                            context,
                          ),

                          SizedBox(height: isSmallScreen ? 10.0.h : 14.0.h),
                        ],
                      ),
                    );

                    return SingleChildScrollView(
                      physics: isSmallScreen
                          ? const BouncingScrollPhysics()
                          : const NeverScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight),
                        child: content,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================
  // Album Art Builder
  // =========================
  Widget _buildAlbumArt(PlayerController player, Song song) {
    final imagePath = player.getImageForSong(song);
    final isLocalFile = imagePath.startsWith('/');

    return isLocalFile
        ? Image.file(
      File(imagePath),
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _buildImagePlaceholder();
      },
    )
        : SafeCachedNetworkImage(
      imageUrl: imagePath,
      fit: BoxFit.cover,
    );
  }

  Widget _buildSongInfo(
      Song song,
      double titleSize,
      double artistSize,
      double albumSize,
      bool isSmall,
      ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? 12.0.w : 20.0.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: titleSize * 1.4,
            child: ScrollingText(
              text: song.title,
              style: GoogleFonts.roboto(
                color: Colors.white,
                fontSize: titleSize,
                fontWeight: FontWeight.bold,
              ),
              speed: 40.0,
              startPause: const Duration(seconds: 10),
              endPause: const Duration(milliseconds: 800),
              gap: 50.0,
            ),
          ),
          SizedBox(height: isSmall ? 4.0.h : 8.0.h),
          SizedBox(
            height: artistSize * 1.4,
            child: Text(
              song.artist,
              style: GoogleFonts.roboto(
                color: Colors.white70,
                fontSize: artistSize,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              textAlign: TextAlign.center,
            ),
          ),
          if (song.album != null) ...[
            SizedBox(height: isSmall ? 4.0.h : 8.0.h),
            SizedBox(
              height: albumSize * 1.4,
              child: Text(
                song.album!,
                style: GoogleFonts.roboto(
                  color: Colors.white54,
                  fontSize: albumSize,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressBar(PlayerController player, bool isSmallScreen) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snapshot) {
        final position = snapshot.data ?? Duration.zero;
        return StreamBuilder<Duration?>(
          stream: player.durationStream,
          builder: (context, snapshot) {
            final duration = snapshot.data ?? Duration.zero;

            final maxMs = duration.inMilliseconds.toDouble();
            final posMs = position.inMilliseconds
                .toDouble()
                .clamp(0.0, maxMs == 0 ? 0.0 : maxMs);

            final canSeek =
                maxMs > 0 && !player.isInitialLoad && !player.isLoading;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: Colors.red,
                    inactiveTrackColor: Colors.white30,
                    thumbColor: Colors.red,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8.w),
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 16.w),
                  ),
                  child: Slider(
                    min: 0,
                    max: maxMs == 0 ? 1 : maxMs,
                    value: maxMs == 0 ? 0 : posMs,
                    onChanged: canSeek
                        ? (value) => player
                        .seek(Duration(milliseconds: value.toInt()))
                        : null,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(position),
                        style: GoogleFonts.roboto(
                          color: Colors.white70,
                          fontSize: isSmallScreen ? 12.0.sp : 14.0.sp,
                        ),
                      ),
                      Text(
                        _formatDuration(duration),
                        style: GoogleFonts.roboto(
                          color: Colors.white70,
                          fontSize: isSmallScreen ? 12.0.sp : 14.0.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ✅ MAIN CONTROLS (prev/next disabled while loading)
  Widget _buildMainControls(
      PlayerController player, double mainSize, double secondarySize) {
    final canPrev =
        player.hasPrevious && !player.isInitialLoad && !player.isLoading;
    final canNext = player.hasNext && !player.isInitialLoad && !player.isLoading;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: Icon(
              Icons.skip_previous,
              color: canPrev ? Colors.white : Colors.white30,
              size: secondarySize,
            ),
            onPressed: canPrev ? player.playPrevious : null,
          ),
          if (player.isInitialLoad)
            Container(
              width: mainSize,
              height: mainSize,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: TimedLoader(
                  color: Colors.red,
                  size: 30.0.w,
                ),
              ),
            )
          else
            IconButton(
              icon: Icon(
                player.isPlaying
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_filled,
                color: Colors.red,
                size: mainSize,
              ),
              onPressed:
              (player.isLoading || player.isInitialLoad) ? null : player.togglePlayPause,
            ),
          IconButton(
            icon: Icon(
              Icons.skip_next,
              color: canNext ? Colors.white : Colors.white30,
              size: secondarySize,
            ),
            onPressed: canNext ? player.playNext : null,
          ),
        ],
      ),
    );
  }

  Widget _buildSecondaryControls(
      PlayerController player,
      double iconSize,
      Song song,
      BuildContext context,
      ) {
    return Consumer<DownloadProvider>(
      builder: (context, downloadProvider, child) {
        return FutureBuilder<bool>(
          // NOTE: if you still see jank here, cache this result in DownloadProvider.
          future: downloadProvider.checkIfDownloaded(song),
          builder: (context, snapshot) {
            final isDownloaded = snapshot.data ?? false;
            final isDownloading = downloadProvider.isDownloading(song.id);
            final downloadError = downloadProvider.getDownloadError(song.id);

            return Container(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: player.isFavoriteLoading
                        ? SizedBox(
                      width: 24.w,
                      height: 24.h,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.w,
                        valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.red),
                      ),
                    )
                        : Icon(
                      player.isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: player.isOfflineMode
                          ? Colors.grey
                          : (player.isFavorite ? Colors.red : Colors.white),
                      size: iconSize,
                    ),
                    onPressed: player.isFavoriteLoading ||
                        player.isInitialLoad ||
                        player.isLoading ||
                        player.isOfflineMode
                        ? null
                        : () => player.toggleFavorite(),
                  ),
                  IconButton(
                    icon: Icon(Icons.share,
                        color: player.isOfflineMode ? Colors.grey : Colors.white,
                        size: iconSize),
                    onPressed: player.isInitialLoad || player.isLoading || player.isOfflineMode
                        ? null
                        : () => _shareSong(context, song),
                  ),
                  _buildDownloadButton(
                    context: context,
                    song: song,
                    isDownloaded: isDownloaded,
                    isDownloading: isDownloading,
                    downloadError: downloadError,
                    downloadProvider: downloadProvider,
                    iconSize: iconSize,
                    player: player,
                  ),
                  IconButton(
                    icon: Icon(Icons.playlist_add,
                        color: player.isOfflineMode ? Colors.grey : Colors.white,
                        size: iconSize),
                    onPressed: player.isInitialLoad || player.isLoading || player.isOfflineMode
                        ? null
                        : () => _addToPlaylist(context, song),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDownloadButton({
    required BuildContext context,
    required Song song,
    required bool isDownloaded,
    required bool isDownloading,
    required String? downloadError,
    required DownloadProvider downloadProvider,
    required double iconSize,
    required PlayerController player,
  }) {
    if (isDownloading) {
      return SizedBox(
        width: iconSize,
        height: iconSize,
        child: CircularProgressIndicator(
          strokeWidth: 2.w,
          valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
        ),
      );
    }

    if (downloadError != null) {
      return IconButton(
        icon: Icon(Icons.error, color: Colors.red, size: iconSize),
        onPressed: () {
          downloadProvider.clearError(song.id);
          _handleDownload(context, song, downloadProvider);
        },
        tooltip: 'Retry Download',
      );
    }

    return IconButton(
      icon: Icon(
        isDownloaded ? Icons.download_done : Icons.download,
        color: isDownloaded ? Colors.green : Colors.white,
        size: iconSize,
      ),
      onPressed: (player.isOfflineMode || player.isInitialLoad || player.isLoading)
          ? null
          : () => _handleDownload(context, song, downloadProvider),
      tooltip: isDownloaded ? 'Downloaded' : 'Download',
    );
  }

  void _handleDownload(
      BuildContext context, Song song, DownloadProvider downloadProvider) async {
    if (song.price > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.black,
          title: Text(
            'Purchase Song',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18.sp,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                song.title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 4.h),
              Text('by ${song.artist}',
                  style: TextStyle(color: Colors.white70, fontSize: 14.sp)),
              SizedBox(height: 16.h),
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: Colors.green),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Price:',
                        style: TextStyle(color: Colors.white, fontSize: 14.sp)),
                    Text('£${song.price.toStringAsFixed(2)}',
                        style: TextStyle(
                            color: Colors.green,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'You will be redirected to PayPal to complete your purchase.',
                style: TextStyle(color: Colors.white70, fontSize: 14.sp),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('CANCEL',
                  style: TextStyle(color: Colors.white, fontSize: 14.sp)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text('PROCEED TO PAYMENT',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
            ),
          ],
        ),
      );

      if (proceed != true) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Redirecting to PayPal...', style: TextStyle(fontSize: 14.sp)),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );

      final paymentService = SongPaymentService();
      final paymentResult =
      await paymentService.processSongPayment(song: song, context: context);

      if (paymentResult.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment successful! Downloading ${song.title}...',
                style: TextStyle(fontSize: 14.sp)),
            backgroundColor: Colors.green,
          ),
        );

        await downloadProvider.downloadSong(song: song, context: context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: ${paymentResult.message}',
                style: TextStyle(fontSize: 14.sp)),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } else {
      await downloadProvider.downloadSong(song: song, context: context);
    }
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: Colors.grey[800],
      child: Center(
        child: Icon(Icons.music_note, color: Colors.white, size: 50.w),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  // ===== bottom sheets/dialogs =====

  void _showMoreOptions(BuildContext context, PlayerController player) {
    if (player.isInitialLoad) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.info, color: Colors.white, size: 24.w),
                title: Text('Song Info',
                    style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                onTap: () {
                  Navigator.pop(context);
                  _showSongInfo(context, player.currentSong!);
                },
              ),
              Consumer<DownloadProvider>(
                builder: (context, downloadProvider, child) {
                  return FutureBuilder<bool>(
                    future: downloadProvider.checkIfDownloaded(player.currentSong!),
                    builder: (context, snapshot) {
                      final isDownloaded = snapshot.data ?? false;
                      return ListTile(
                        leading: Icon(
                          isDownloaded ? Icons.download_done : Icons.download,
                          color: isDownloaded ? Colors.green : Colors.white,
                          size: 24.w,
                        ),
                        title: Text(
                          isDownloaded ? 'Downloaded' : 'Download',
                          style: TextStyle(color: Colors.white, fontSize: 16.sp),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          if (isDownloaded) {
                            _showDownloadOptions(
                              context,
                              player.currentSong!,
                              downloadProvider,
                            );
                          } else if (!player.isOfflineMode && !player.isLoading) {
                            _handleDownload(
                              context,
                              player.currentSong!,
                              downloadProvider,
                            );
                          }
                        },
                      );
                    },
                  );
                },
              ),
              ListTile(
                leading:
                Icon(Icons.download_for_offline, color: Colors.white, size: 24.w),
                title: Text('My Downloads',
                    style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DownloadsScreen()),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDownloadOptions(
      BuildContext context, Song song, DownloadProvider downloadProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.play_arrow, color: Colors.white, size: 24.w),
                title: Text('Play Downloaded',
                    style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                onTap: () {
                  Navigator.pop(context);
                  _playDownloadedSong(context, song);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete, color: Colors.red, size: 24.w),
                title: Text('Delete Download',
                    style: TextStyle(color: Colors.red, fontSize: 16.sp)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteDownload(context, song, downloadProvider);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _playDownloadedSong(BuildContext context, Song song) {
    final downloadProvider =
    Provider.of<DownloadProvider>(context, listen: false);

    downloadProvider.playDownloadedSong(song, context).then((_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Now playing: ${song.title}',
                style: TextStyle(fontSize: 14.sp)),
            backgroundColor: Colors.green,
          ),
        );
      }
    });
  }

  void _deleteDownload(
      BuildContext context, Song song, DownloadProvider downloadProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: Text('Delete Download',
            style: TextStyle(color: Colors.white, fontSize: 18.sp)),
        content: Text(
          'Are you sure you want to delete "${song.title}"?',
          style: TextStyle(color: Colors.white70, fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL',
                style: TextStyle(color: Colors.white, fontSize: 14.sp)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              downloadProvider.deleteDownloadedSong(song);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted: ${song.title}',
                        style: TextStyle(fontSize: 14.sp)),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            child: Text('DELETE',
                style: TextStyle(color: Colors.red, fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }

  void _showSongInfo(BuildContext context, Song song) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text('Song Info',
              style: TextStyle(color: Colors.white, fontSize: 18.sp)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Title: ${song.title}',
                  style: TextStyle(color: Colors.white, fontSize: 14.sp)),
              Text('Artist: ${song.artist}',
                  style: TextStyle(color: Colors.white, fontSize: 14.sp)),
              if (song.album != null)
                Text('Album: ${song.album}',
                    style: TextStyle(color: Colors.white, fontSize: 14.sp)),
              if (song.isInstrumental)
                Text('Type: Instrumental',
                    style: TextStyle(
                        color: Colors.green,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold)),
              if (song.isExplicit)
                Text('Content: Explicit',
                    style: TextStyle(
                        color: Colors.red,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold)),
              if (song.isNewRelease)
                Text('Release: New Release',
                    style: TextStyle(
                        color: Colors.purpleAccent,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold)),
              if (song.producers.isNotEmpty)
                Text('Producers: ${song.producers.join(", ")}',
                    style: TextStyle(color: Colors.white70, fontSize: 14.sp)),
              if (song.isrcCode != null)
                Text('ISRC: ${song.isrcCode}',
                    style: TextStyle(color: Colors.white70, fontSize: 14.sp)),
              SizedBox(height: 16.h),
            ],
          ),
          actions: [
            TextButton(
              child: Text('CLOSE',
                  style: TextStyle(color: Colors.red, fontSize: 14.sp)),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        );
      },
    );
  }

  Future<void> _shareSong(BuildContext context, Song song) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      await apiService.trackShare(shareId: song.id, specificPlatform: 'app');

      final sharePlatform = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Colors.grey[900],
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.all(16.w),
              child: Text(
                'Share ${song.title}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.share, color: Colors.white, size: 24.w),
              title: Text('More sharing options',
                  style: TextStyle(color: Colors.white, fontSize: 16.sp)),
              onTap: () => Navigator.pop(context, 'more'),
            ),
            ListTile(
              leading: Image.asset(
                'assets/images/whatsapp.png',
                width: 50.w,
                height: 40.h,
                color: Colors.green,
              ),
              title: Text('WhatsApp',
                  style: TextStyle(color: Colors.white, fontSize: 16.sp)),
              onTap: () => Navigator.pop(context, 'whatsapp'),
            ),
            ListTile(
              leading: Icon(Icons.facebook, color: Colors.blue, size: 24.w),
              title: Text('Facebook',
                  style: TextStyle(color: Colors.white, fontSize: 16.sp)),
              onTap: () => Navigator.pop(context, 'facebook'),
            ),
            ListTile(
              leading: Icon(Icons.email, color: Colors.white, size: 24.w),
              title: Text('Email',
                  style: TextStyle(color: Colors.white, fontSize: 16.sp)),
              onTap: () => Navigator.pop(context, 'email'),
            ),
          ],
        ),
      );

      if (sharePlatform != null) {
        if (sharePlatform != 'more') {
          await apiService.trackShare(
              shareId: song.id, specificPlatform: sharePlatform);
        }

        await Share.share(
          'Check out this song: ${song.title} by ${song.artist} ${song.isInstrumental ? '[INSTRUMENTAL]' : ''}',
          subject: 'Music Sharing',
        );

        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(
              sharePlatform == 'more'
                  ? 'Shared ${song.title}'
                  : 'Shared ${song.title} via $sharePlatform',
              style: TextStyle(fontSize: 14.sp),
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Failed to share: $e', style: TextStyle(fontSize: 14.sp)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _addToPlaylist(BuildContext context, Song song) {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (context) {
        return FutureBuilder<List<Playlist>>(
          future: apiService.fetchUserPlaylists(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: TimedLoader(
                  color: Colors.white,
                  size: 30.0.w,
                ),
              );
            }

            if (snapshot.hasError) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('Failed to load playlists: ${snapshot.error}',
                        style: TextStyle(fontSize: 14.sp)),
                    backgroundColor: Colors.red,
                  ),
                );
              });

              return Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error, color: Colors.red, size: 48.w),
                    SizedBox(height: 16.h),
                    Text('Failed to load playlists',
                        style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                    SizedBox(height: 16.h),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Close', style: TextStyle(fontSize: 14.sp)),
                    ),
                  ],
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.playlist_add, color: Colors.grey, size: 48.w),
                    SizedBox(height: 16.h),
                    Text('You have no playlists yet',
                        style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                    SizedBox(height: 16.h),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Create Playlist',
                          style: TextStyle(fontSize: 14.sp)),
                    ),
                  ],
                ),
              );
            }

            final playlists = snapshot.data!;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Text(
                    'Add to Playlist',
                    style: GoogleFonts.roboto(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Divider(color: Colors.grey[800], height: 1),
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (context, index) {
                      final playlist = playlists[index];
                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(4.r),
                          child: SafeCachedNetworkImage(
                            imageUrl: playlist.image,
                            width: 40.w,
                            height: 40.h,
                          ),
                        ),
                        title: Text(
                          playlist.name,
                          style: TextStyle(color: Colors.white, fontSize: 16.sp),
                        ),
                        onTap: () async {
                          try {
                            await apiService.addSongToPlaylist(
                              playlistId: playlist.id,
                              musicId: song.id,
                            );
                            Navigator.pop(context);
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text('Added to ${playlist.name}',
                                    style: TextStyle(fontSize: 14.sp)),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            Navigator.pop(context);
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text('Failed to add: $e',
                                    style: TextStyle(fontSize: 14.sp)),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(8.w),
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel',
                        style: TextStyle(color: Colors.white, fontSize: 14.sp)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ✅ Pulsing Border (OUTWARD pulse) — lighter so artwork stays clear
class PulsingBorder extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final bool enabled;

  const PulsingBorder({
    Key? key,
    required this.child,
    this.borderRadius = 15,
    this.enabled = true,
  }) : super(key: key);

  @override
  State<PulsingBorder> createState() => _PulsingBorderState();
}

class _PulsingBorderState extends State<PulsingBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  final double baseBorder = 1.2;
  final double growthBorder = 0.8;

  final double maxScaleGrow = 0.035;

  final double baseBlur = 10.0;
  final double maxBlurExtra = 10.0;
  final double baseSpread = 0.2;
  final double maxSpreadExtra = 1.2;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    if (widget.enabled) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant PulsingBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      if (widget.enabled) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final t = _pulse.value;
                final scale = 1.0 + (t * maxScaleGrow);
                final borderOpacity = 0.12 + (t * 0.18);

                return Transform.scale(
                  scale: scale,
                  alignment: Alignment.center,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.borderRadius.r),
                      border: Border.all(
                        color: Colors.redAccent.withOpacity(borderOpacity),
                        width: (baseBorder + (t * growthBorder)).w,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.05),
                          blurRadius: (baseBlur + (t * maxBlurExtra)).r,
                          spreadRadius: (baseSpread + (t * maxSpreadExtra)).r,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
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

class _AnimatedWaveformState extends State<AnimatedWaveform>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller =
    AnimationController(duration: const Duration(milliseconds: 800), vsync: this)
      ..repeat(reverse: true);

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

/// ✅ ScrollingText (sanitised: no setState during build)
class ScrollingText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final double speed;
  final Duration startPause;
  final Duration endPause;
  final double gap;

  const ScrollingText({
    Key? key,
    required this.text,
    required this.style,
    this.speed = 20.0,
    this.startPause = const Duration(seconds: 2),
    this.endPause = const Duration(seconds: 1),
    this.gap = 60.0,
  }) : super(key: key);

  @override
  State<ScrollingText> createState() => _ScrollingTextState();
}

class _ScrollingTextState extends State<ScrollingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Animation<double>? _animation;

  double _textWidth = 0;
  double _boxWidth = 0;
  bool _needsScroll = false;

  String? _lastText;
  int? _lastWidthInt;

  bool _running = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _safeSetState() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _measureAndMaybeStart(double maxWidth) {
    if (maxWidth <= 0) return;

    final widthInt = maxWidth.round();
    final textChanged = _lastText != widget.text;
    final widthChanged = _lastWidthInt != widthInt;

    if (!textChanged && !widthChanged) return;

    _lastText = widget.text;
    _lastWidthInt = widthInt;

    _boxWidth = maxWidth;

    final tp = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    _textWidth = tp.width;
    _needsScroll = _textWidth > _boxWidth;

    _controller.stop();
    _controller.reset();
    _animation = null;
    _running = false;

    if (_needsScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startPingPong();
      });
    } else {
      _safeSetState();
    }
  }

  double get _leftExit => -(_textWidth + widget.gap);
  double get _rightEntry => _boxWidth + widget.gap;

  Duration _durationForDistance(double distancePx) {
    final seconds = (distancePx / widget.speed).clamp(0.8, 240.0);
    return Duration(milliseconds: (seconds * 1000).round());
  }

  Future<void> _startPingPong() async {
    if (!mounted || !_needsScroll || _running) return;
    _running = true;

    await Future.delayed(widget.startPause);
    if (!mounted || !_needsScroll) {
      _running = false;
      return;
    }

    while (mounted && _needsScroll) {
      final distance = 0.0 - _leftExit;
      _controller.duration = _durationForDistance(distance);
      _animation = Tween<double>(begin: 0.0, end: _leftExit).animate(
        CurvedAnimation(parent: _controller, curve: Curves.linear),
      );

      _safeSetState();
      await _controller.forward(from: 0.0);
      if (!mounted || !_needsScroll) break;

      await Future.delayed(widget.endPause);
      if (!mounted || !_needsScroll) break;

      _controller.stop();
      _controller.reset();
      _animation = AlwaysStoppedAnimation<double>(_rightEntry);
      _safeSetState();

      await Future.delayed(const Duration(milliseconds: 60));
      if (!mounted || !_needsScroll) break;

      final distBack = (_rightEntry - 0.0).abs();
      _controller.duration = _durationForDistance(distBack);
      _animation = Tween<double>(begin: _rightEntry, end: 0.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.linear),
      );

      _safeSetState();
      await _controller.forward(from: 0.0);
      if (!mounted || !_needsScroll) break;

      await Future.delayed(widget.endPause);
      if (!mounted || !_needsScroll) break;
    }

    _running = false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _measureAndMaybeStart(constraints.maxWidth);

        if (!_needsScroll) {
          return ClipRect(
            child: Align(
              alignment: Alignment.center,
              child: Text(
                widget.text,
                style: widget.style,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ClipRect(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final dx = _animation?.value ?? 0.0;

              return Align(
                alignment: Alignment.centerLeft,
                child: Transform.translate(
                  offset: Offset(dx, 0),
                  child: Text(
                    widget.text,
                    style: widget.style,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class TimedLoader extends StatelessWidget {
  final Color color;
  final double size;

  const TimedLoader({
    Key? key,
    this.color = Colors.red,
    this.size = 50.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SpinKitCircle(color: color, size: size);
  }
}

class SafeCachedNetworkImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;

  const SafeCachedNetworkImage({
    Key? key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isValidUrl =
        imageUrl.isNotEmpty && Uri.tryParse(imageUrl)?.isAbsolute == true;

    if (!isValidUrl) {
      return Container(
        color: Colors.grey[800],
        child: Center(
          child: Icon(Icons.music_note, color: Colors.white, size: 50.w),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      placeholder: (context, url) => Container(
        color: Colors.grey[800],
        child: const Center(
          child: CircularProgressIndicator(color: Colors.red),
        ),
      ),
      errorWidget: (context, url, error) => Container(
        color: Colors.grey[800],
        child: Center(
          child: Icon(Icons.music_note, color: Colors.white, size: 50.w),
        ),
      ),
    );
  }
}
