import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/beat_store_response.dart';
import 'package:spyda_music/core/models/cart_model.dart';
import 'package:spyda_music/services/cart_provider.dart';

class BeatStoreDetailScreen extends StatefulWidget {
  final int productId;

  const BeatStoreDetailScreen({Key? key, required this.productId}) : super(key: key);

  @override
  _BeatStoreDetailScreenState createState() => _BeatStoreDetailScreenState();
}

class _BeatStoreDetailScreenState extends State<BeatStoreDetailScreen> {
  late Future<BeatStoreProductDetail> _productFuture;
  final ApiService _apiService = ApiService();
  int? _selectedLicenceId;
  int _quantity = 1;
  String _productTitle = '';

  // Audio player
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _currentAudioUrl;

  // List of unsupported audio formats by ExoPlayer
  final List<String> _unsupportedFormats = [
    'wma', 'aiff', 'ra', 'rm', 'mid', 'midi', 'amr', '3ga',
    'm4p', 'asf', 'wax', 'wmv', 'vox', 'dss', 'dvf', 'gsm',
    'dct', 'vox', 'cda', 'ivs', 'm4b', 'act', 'aac', 'mpc'
  ];

  @override
  void initState() {
    super.initState();
    _productFuture = _fetchProductDetail();
    _setupAudioPlayer();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _setupAudioPlayer() {
    _audioPlayer.playerStateStream.listen((state) {
      setState(() {
        _isPlaying = state.playing;
        _isLoading = state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering;
      });
    });

    _audioPlayer.playbackEventStream.listen((event) {}, onError: (e) {
      setState(() => _isLoading = false);
      // Don't show error snackbar for format issues - we handle them differently
      if (!e.toString().contains('UnrecognizedInputFormatException') &&
          !e.toString().contains('could not read the stream')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }

  Future<BeatStoreProductDetail> _fetchProductDetail() async {
    try {
      final product = await _apiService.fetchBeatStoreDetail(widget.productId);
      if (product.licences.isNotEmpty) {
        _selectedLicenceId = product.licences.first.id;
      }
      if (mounted) {
        setState(() {
          _productTitle = product.name;
        });
      }
      return product;
    } catch (e) {
      throw Exception('Failed to load product details: $e');
    }
  }

  // Check if audio format is supported by ExoPlayer
  bool _isAudioFormatSupported(String audioUrl) {
    try {
      final uri = Uri.parse(audioUrl);
      final path = uri.path;
      if (path.isEmpty) return false;

      final extension = path.split('.').last.toLowerCase();
      return !_unsupportedFormats.contains(extension);
    } catch (e) {
      return false;
    }
  }

  // Get file extension for debugging
  String _getFileExtension(String url) {
    try {
      final uri = Uri.parse(url);
      final path = uri.path;
      if (path.isEmpty) return 'unknown';
      return path.split('.').last.toLowerCase();
    } catch (e) {
      return 'error';
    }
  }

  // Open audio in external player
  Future<void> _openInExternalPlayer(String url) async {
    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot open audio file'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open audio: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _playSupportedAudio(String url) async {
    try {
      setState(() => _isLoading = true);
      await _audioPlayer.stop();
      await _audioPlayer.setUrl(url);
      _currentAudioUrl = url;
      await _audioPlayer.play();
    } catch (e) {
      setState(() => _isLoading = false);
      // If just_audio fails even for "supported" format, fall back to external player
      await _openInExternalPlayer(url);
    }
  }

  Future<void> _togglePlay(BeatStoreProductDetail product) async {
    final url = product.audioFile;
    final extension = _getFileExtension(url);

    print('Audio URL: $url');
    print('File extension: $extension');
    print('Is supported: ${_isAudioFormatSupported(url)}');

    if (_isPlaying) {
      // Pause if currently playing
      await _audioPlayer.pause();
      return;
    }

    // Check if format is supported
    final isSupported = _isAudioFormatSupported(url);

    if (!isSupported) {
      // Format not supported - open in external player
      await _openInExternalPlayer(url);
      return;
    }

    // Format is supported - use just_audio
    if (_currentAudioUrl != url) {
      await _playSupportedAudio(url);
    } else {
      await _audioPlayer.play();
    }
  }

  void _addToCart(BeatStoreProductDetail product) {
    if (_selectedLicenceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a license first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final selectedLicence = product.licences.firstWhere(
          (licence) => licence.id == _selectedLicenceId,
    );

    final cartItem = CartItem(
      productId: product.id,
      name: product.name,
      image: product.image,
      price: selectedLicence.price,
      quantity: _quantity,
      productType: 'beat',
      licenceId: selectedLicence.id,
      licenceName: selectedLicence.name,
      audioFile: product.audioFile,
    );

    Provider.of<CartProvider>(context, listen: false).addToCart(cartItem);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added to cart: ${product.name}'),
        backgroundColor: Colors.green,
        action: SnackBarAction(
          label: 'View Cart',
          textColor: Colors.white,
          onPressed: () => Navigator.pushNamed(context, '/cart'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          _productTitle.isNotEmpty ? _productTitle : 'Loading...',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<BeatStoreProductDetail>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: Colors.red, size: 48.w),
                  SizedBox(height: 16.h),
                  Text(
                    'Error loading product details: ${snapshot.error}',
                    style: TextStyle(color: Colors.white, fontSize: 16.sp),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _productFuture = _fetchProductDetail();
                      });
                    },
                    child: Text('Retry', style: TextStyle(fontSize: 14.sp)),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData) {
            return Center(
              child: Text(
                'No product details available',
                style: TextStyle(color: Colors.white, fontSize: 16.sp),
              ),
            );
          }

          final product = snapshot.data!;
          final isAudioSupported = _isAudioFormatSupported(product.audioFile);
          final fileExtension = _getFileExtension(product.audioFile);

          return SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8.r),
                        child: CachedNetworkImage(
                          imageUrl: product.image,
                          width: 250.w,
                          height: 250.h,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            width: 250.w,
                            height: 250.h,
                            color: Colors.grey[800],
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 250.w,
                            height: 250.h,
                            color: Colors.grey[800],
                            child: Icon(Icons.music_note, color: Colors.white, size: 40.w),
                          ),
                        ),
                      ),
                      if (!isAudioSupported)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(Icons.open_in_new, color: Colors.orange, size: 24.w),
                            iconSize: 36.w,
                            onPressed: () => _openInExternalPlayer(product.audioFile),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: _isLoading
                                ? CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              strokeWidth: 2.w,
                            )
                                : Icon(
                              _isPlaying ? Icons.pause : Icons.play_arrow,
                              color: Colors.white,
                              size: 24.w,
                            ),
                            iconSize: 36.w,
                            onPressed: () => _togglePlay(product),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 24.h),
                Text(
                  product.name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  product.categoryName,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 18.sp,
                  ),
                ),
                SizedBox(height: 24.h),
                if (!isAudioSupported) ...[
                  Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: Colors.orange[800]!.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.orange, size: 20.w),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Audio format (.$fileExtension) requires external player',
                                style: TextStyle(
                                  color: Colors.orange[200],
                                  fontSize: 14.sp,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                'Tap the play button to listen in your device\'s audio player',
                                style: TextStyle(
                                  color: Colors.orange[200],
                                  fontSize: 12.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                ],
                ElevatedButton(
                  onPressed: () => _togglePlay(product),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 50.h),
                    backgroundColor: isAudioSupported ? Colors.red : Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    isAudioSupported
                        ? (_isPlaying ? 'Pause Preview' : 'Play Preview')
                        : 'Listen in External Player',
                    style: TextStyle(fontSize: 16.sp),
                  ),
                ),
                SizedBox(height: 24.h),
                Text(
                  'Description',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  product.description.isNotEmpty
                      ? product.description
                      : 'No description available',
                  style: TextStyle(color: Colors.white70, fontSize: 14.sp),
                ),
                SizedBox(height: 24.h),
                if (product.licences.isNotEmpty) ...[
                  Text(
                    'Licenses',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: product.licences.length,
                    separatorBuilder: (context, index) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      final licence = product.licences[index];
                      return GestureDetector(
                        onTap: () => setState(() => _selectedLicenceId = licence.id),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedLicenceId == licence.id
                                ? Colors.grey[700]
                                : Colors.grey[900],
                            borderRadius: BorderRadius.circular(8.r),
                            border: _selectedLicenceId == licence.id
                                ? Border.all(color: Colors.red, width: 2.w)
                                : null,
                          ),
                          padding: EdgeInsets.all(16.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                licence.name,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                '£${licence.price.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.sp,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                licence.formattedUserRights,
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 14.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 24.h),
                ],
                Row(
                  children: [
                    Text(
                      'Quantity:',
                      style: TextStyle(color: Colors.white, fontSize: 16.sp),
                    ),
                    SizedBox(width: 16.w),
                    IconButton(
                      icon: Icon(Icons.remove, color: Colors.white, size: 24.w),
                      onPressed: () => setState(() => _quantity = _quantity > 1 ? _quantity - 1 : 1),
                    ),
                    Text('$_quantity', style: TextStyle(color: Colors.white, fontSize: 16.sp)),
                    IconButton(
                      icon: Icon(Icons.add, color: Colors.white, size: 24.w),
                      onPressed: () => setState(() => _quantity++),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
                ElevatedButton(
                  onPressed: () => _addToCart(product),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 50.h),
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: Text('ADD TO CART', style: TextStyle(fontSize: 16.sp)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}