import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/providers/download_provider.dart';

class DownloadButton extends StatefulWidget {
  final Song song;
  final double size;
  final Color color;

  const DownloadButton({
    Key? key,
    required this.song,
    this.size = 24.0,
    this.color = Colors.white,
  }) : super(key: key);

  @override
  _DownloadButtonState createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<DownloadButton> {
  bool _checkingDownload = false;
  bool _isDownloaded = false;

  @override
  void initState() {
    super.initState();
    _checkDownloadStatus();
  }

  Future<void> _checkDownloadStatus() async {
    setState(() => _checkingDownload = true);

    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
    _isDownloaded = await downloadProvider.checkIfDownloaded(widget.song);

    setState(() => _checkingDownload = false);
  }

  void _handleDownload() async {
    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);

    if (_isDownloaded) {
      // Already downloaded - show options
      _showDownloadOptions();
    } else {
      // Start download
      await downloadProvider.downloadSong(
        song: widget.song,
        context: context,
      );

      // Refresh status
      await _checkDownloadStatus();
    }
  }

  void _showDownloadOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)), // Updated to .r
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.all(16.w), // Updated to .w
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.play_arrow, color: Colors.white, size: 24.w), // Updated to .w
              title: Text(
                'Play Downloaded',
                style: TextStyle(color: Colors.white, fontSize: 16.sp), // Updated to .sp
              ),
              onTap: () {
                Navigator.pop(context);
                _playDownloadedSong();
              },
            ),
            ListTile(
              leading: Icon(Icons.delete, color: Colors.red, size: 24.w), // Updated to .w
              title: Text(
                'Delete Download',
                style: TextStyle(color: Colors.red, fontSize: 16.sp), // Updated to .sp
              ),
              onTap: () {
                Navigator.pop(context);
                _deleteDownload();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _playDownloadedSong() {
    // Implement playback of downloaded song
    // You can modify your PlayerController to handle local files
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Playing downloaded: ${widget.song.title}',
          style: TextStyle(fontSize: 14.sp), // Updated to .sp
        ),
      ),
    );
  }

  void _deleteDownload() async {
    final downloadProvider = Provider.of<DownloadProvider>(context, listen: false);
    await downloadProvider.deleteDownloadedSong(widget.song);
    await _checkDownloadStatus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Deleted: ${widget.song.title}',
          style: TextStyle(fontSize: 14.sp), // Updated to .sp
        ),
        backgroundColor: Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final downloadProvider = Provider.of<DownloadProvider>(context);
    final isDownloading = downloadProvider.isDownloading(widget.song.id);
    final downloadError = downloadProvider.getDownloadError(widget.song.id);

    if (_checkingDownload) {
      return SizedBox(
        width: widget.size.w, // Updated to .w
        height: widget.size.h, // Updated to .h
        child: CircularProgressIndicator(
          strokeWidth: 2.w, // Updated to .w
          valueColor: AlwaysStoppedAnimation<Color>(widget.color),
        ),
      );
    }

    if (isDownloading) {
      return SizedBox(
        width: widget.size.w, // Updated to .w
        height: widget.size.h, // Updated to .h
        child: CircularProgressIndicator(
          strokeWidth: 2.w, // Updated to .w
          valueColor: AlwaysStoppedAnimation<Color>(widget.color),
        ),
      );
    }

    if (downloadError != null) {
      return IconButton(
        icon: Icon(
            Icons.error,
            color: Colors.red,
            size: widget.size.w // Updated to .w
        ),
        onPressed: () {
          downloadProvider.clearError(widget.song.id);
          _handleDownload();
        },
        tooltip: 'Retry Download',
        iconSize: widget.size.w, // Updated to .w
      );
    }

    return IconButton(
      icon: Icon(
        _isDownloaded ? Icons.download_done : Icons.download,
        color: _isDownloaded ? Colors.green : widget.color,
        size: widget.size.w, // Updated to .w
      ),
      onPressed: _handleDownload,
      tooltip: _isDownloaded ? 'Downloaded' : 'Download',
      iconSize: widget.size.w, // Updated to .w
    );
  }
}