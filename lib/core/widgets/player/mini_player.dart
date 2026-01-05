import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../player/player_controller.dart';
import 'full_screen_player.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final player = Provider.of<PlayerController>(context);

    if (player.currentSong == null) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if (player.isLoading || player.isInitialLoad) return;

        final double swipeVelocity = details.primaryVelocity ?? 0;
        final double swipeThreshold = 100.w;

        if (swipeVelocity > swipeThreshold && player.hasPrevious) {
          player.playPrevious();
        } else if (swipeVelocity < -swipeThreshold && player.hasNext) {
          player.playNext();
        }
      },
      child: _buildPlayerContent(player, context),
    );
  }

  Widget _buildPlayerContent(PlayerController player, BuildContext context) {
    final song = player.currentSong!;
    final imagePath = player.getImageForSong(song);
    final isLocalFile = imagePath.startsWith('/');
    final isValidUrl = imagePath.isNotEmpty && Uri.tryParse(imagePath)?.isAbsolute == true;

    return GestureDetector(
      onTap: () {
        if (player.isLoading || player.isInitialLoad) return;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const FullScreenPlayer()),
        );
      },
      child: Container(
        height: 70.h,
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(0), // keep flat unless you want rounded mini player
        ),
        child: Stack(
          children: [
            // ===== Background artwork =====
            Positioned.fill(
              child: (player.isLoading || player.isInitialLoad)
                  ? const SizedBox.shrink()
                  : Opacity(
                opacity: 0.35, // base visibility of artwork
                child: isLocalFile
                    ? Image.file(
                  File(imagePath),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                )
                    : (isValidUrl
                    ? CachedNetworkImage(
                  imageUrl: imagePath,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                )
                    : const SizedBox.shrink()),
              ),
            ),

            // ===== Dark overlay to make background darker =====
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.88), // <-- DARKNESS CONTROL (0.82–0.92)
              ),
            ),

            // ===== Foreground content =====
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  // Album art with pulsing border + loading overlay
                  Stack(
                    children: [
                      PulsingBorder(
                        enabled: player.isPlaying && !player.isLoading && !player.isInitialLoad,
                        borderRadius: 6, // mini cover radius
                        borderWidthMin: 1.5,
                        borderWidthMax: 3.0,
                        glowMin: 10,
                        glowMax: 28,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6.r),
                          child: SizedBox(
                            width: 50.w,
                            height: 50.h,
                            child: (player.isLoading || player.isInitialLoad)
                                ? _buildPlaceholderImage()
                                : _buildAlbumArt(player),
                          ),
                        ),
                      ),

                      if (player.isLoading || player.isInitialLoad)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black54,
                            child: Center(
                              child: TimedLoader(
                                color: Colors.red,
                                size: 20.0,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),

                  SizedBox(width: 16.w),

                  // Song Info
                  Expanded(
                    child: SizedBox(
                      height: 50.h,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              song.title,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.sp,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Flexible(
                            child: Text(
                              (player.isLoading || player.isInitialLoad) ? 'Loading...' : song.artist,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12.sp,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Play / Pause / Loader
                  if (player.isInitialLoad || player.isLoading)
                    Padding(
                      padding: EdgeInsets.all(8.w),
                      child: TimedLoader(
                        color: Colors.white,
                        size: 24.0,
                      ),
                    )
                  else
                    IconButton(
                      icon: Icon(
                        player.isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 24.w,
                      ),
                      onPressed: player.togglePlayPause,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumArt(PlayerController player) {
    final song = player.currentSong!;
    final imagePath = player.getImageForSong(song);
    final isLocalFile = imagePath.startsWith('/');

    if (isLocalFile) {
      return Image.file(
        File(imagePath),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholderImage();
        },
      );
    }

    // Prefer the same path you used, but fall back to song.image if needed
    final url = (imagePath.isNotEmpty && Uri.tryParse(imagePath)?.isAbsolute == true)
        ? imagePath
        : (song.image.isNotEmpty ? song.image : '');

    if (url.isEmpty) return _buildPlaceholderImage();

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, __) => _buildPlaceholderImage(),
      errorWidget: (_, __, ___) => _buildPlaceholderImage(),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: Colors.grey[800],
      child: Center(
        child: Icon(Icons.music_note, color: Colors.white, size: 24.w),
      ),
    );
  }
}

class TimedLoader extends StatefulWidget {
  final Color color;
  final double size;

  const TimedLoader({
    Key? key,
    this.color = Colors.red,
    this.size = 50.0,
  }) : super(key: key);

  @override
  State<TimedLoader> createState() => _TimedLoaderState();
}

class _TimedLoaderState extends State<TimedLoader> {
  bool _showLoader = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _showLoader = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _showLoader
        ? SizedBox(
      width: widget.size.w,
      height: widget.size.h,
      child: CircularProgressIndicator(
        strokeWidth: 2.w,
        valueColor: AlwaysStoppedAnimation<Color>(widget.color),
      ),
    )
        : const SizedBox.shrink();
  }
}

/// Pulsing red border + glow.
/// Designed to NOT change your layout size (no extra padding/margin),
/// so the border shouldn’t look taller/wider than the artwork.
class PulsingBorder extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final bool enabled;

  // Tuning
  final double borderWidthMin;
  final double borderWidthMax;
  final double glowMin;
  final double glowMax;
  final int durationMs;

  const PulsingBorder({
    Key? key,
    required this.child,
    this.borderRadius = 8,
    this.enabled = true,
    this.borderWidthMin = 2.0,
    this.borderWidthMax = 4.0,
    this.glowMin = 10.0,
    this.glowMax = 22.0,
    this.durationMs = 1100,
  }) : super(key: key);

  @override
  State<PulsingBorder> createState() => _PulsingBorderState();
}

class _PulsingBorderState extends State<PulsingBorder> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMs),
    );
    _t = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    if (widget.enabled) {
      _controller.repeat(reverse: true);
    }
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
    // Keep a clean static border when disabled
    if (!widget.enabled) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
          border: Border.all(
            color: Colors.redAccent.withOpacity(0.70),
            width: widget.borderWidthMin.w,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.redAccent.withOpacity(0.18),
              blurRadius: widget.glowMin.r,
              spreadRadius: 0,
            ),
          ],
        ),
        child: widget.child,
      );
    }

    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final v = _t.value; // 0..1
        final borderW = (widget.borderWidthMin + (widget.borderWidthMax - widget.borderWidthMin) * v).w;
        final glow = (widget.glowMin + (widget.glowMax - widget.glowMin) * v).r;
        final alpha = (0.5 + (0.5 * v)).clamp(0.0, 1.0);

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius.r),
            border: Border.all(
              color: Colors.redAccent.withOpacity(alpha),
              width: borderW,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.redAccent.withOpacity(alpha * 0.55),
                blurRadius: glow,
                spreadRadius: 0,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
