// lib/features/producers/producer_beat_store_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/producer_beat_store.dart';
import 'package:spyda_music/core/models/cart_model.dart';
import 'package:spyda_music/services/cart_provider.dart';

enum SortOption { alphabetical, newest, price, plays }

class ProducerBeatStoreDetailScreen extends StatefulWidget {
  final int productId;
  final String producerName;
  final String producerSlug;

  const ProducerBeatStoreDetailScreen({
    Key? key,
    required this.productId,
    required this.producerName,
    required this.producerSlug,
  }) : super(key: key);

  @override
  _ProducerBeatStoreDetailScreenState createState() => _ProducerBeatStoreDetailScreenState();
}

class _ProducerBeatStoreDetailScreenState extends State<ProducerBeatStoreDetailScreen> with SingleTickerProviderStateMixin {
  late Future<ProducerBeatStoreItem> _productFuture;
  final ApiService _apiService = ApiService();
  int? _selectedLicenceId;
  int _quantity = 1;
  SortOption _sortOption = SortOption.newest;
  late AnimationController _animationController;
  bool _isBiographyExpanded = false;

  // Audio player
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _currentAudioUrl;

  // Current beat for state management
  ProducerBeatStoreItem? _currentBeat;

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
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _animationController.dispose();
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

  Future<ProducerBeatStoreItem> _fetchProductDetail() async {
    try {
      final product = await _apiService.fetchProducerBeatStoreDetail(
        widget.productId,
        widget.producerSlug,
      );

      if (product.licenceData.isNotEmpty) {
        _selectedLicenceId = product.licenceData.first.id;
      }
      if (mounted) {
        setState(() {
          _currentBeat = product;
        });
      }
      return product;
    } catch (e) {
      throw Exception('Failed to load product details: $e');
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _productFuture = _fetchProductDetail();
    });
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

  Future<void> _togglePlay(ProducerBeatStoreItem product) async {
    final url = product.audioFile;
    final extension = _getFileExtension(url);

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

  void _addToCart(ProducerBeatStoreItem product) {
    if (_selectedLicenceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a license first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final selectedLicence = product.licenceData.firstWhere(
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

  Widget _buildBadge(String text, Color color, {bool isLarge = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isLarge ? 10.w : 8.w,
        vertical: isLarge ? 6.h : 5.h,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.9),
        borderRadius: BorderRadius.circular(8.r),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 3.r,
            offset: Offset(0, 2.h),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: isLarge ? 12.sp : 11.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPlayingIndicator() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildEqualizerBar(0),
            SizedBox(width: 2.w),
            _buildEqualizerBar(1),
            SizedBox(width: 2.w),
            _buildEqualizerBar(2),
          ],
        );
      },
    );
  }

  Widget _buildEqualizerBar(int index) {
    final double animationValue = _animationController.value;
    final double height = 4.h + (4.h * ((animationValue + index * 0.2) % 1));

    return Container(
      width: 3.w,
      height: height,
      color: Colors.red,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Custom AppBar - MATCHING ARTIST DETAIL SCREEN
            Container(
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                children: [
                  // Back button
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white, size: 20.w),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                  SizedBox(width: 8.w),

                  // Title
                  Expanded(
                    child: FutureBuilder<ProducerBeatStoreItem>(
                      future: _productFuture,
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
                          'Beat Store',
                          style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),

                  // Action buttons - SIMILAR TO ARTIST DETAIL
                  IconButton(
                    icon: Icon(Icons.refresh, color: Colors.white, size: 20.w),
                    onPressed: _refreshData,
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshData,
                color: Colors.red,
                backgroundColor: Colors.black,
                child: FutureBuilder<ProducerBeatStoreItem>(
                  future: _productFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingScreen();
                    }

                    if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error!);
                    }

                    if (!snapshot.hasData) {
                      return _buildEmptyState();
                    }

                    final product = snapshot.data!;
                    final isAudioSupported = _isAudioFormatSupported(product.audioFile);
                    final fileExtension = _getFileExtension(product.audioFile);

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Producer Info Section (without image)
                          _buildProducerInfoSection(product, widget.producerName, isAudioSupported),
                          SizedBox(height: 16.h),

                          // Buttons at the top
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.w),
                            child: Column(
                              children: [
                                // Play Preview Button - TOP
                                _buildPlayButton(product, isAudioSupported),
                                SizedBox(height: 12.h),

                                // Add to Cart Button - TOP
                                _buildAddToCartButton(product),
                              ],
                            ),
                          ),
                          SizedBox(height: 24.h),

                          // License Section
                          if (product.licenceData.isNotEmpty)
                            _buildLicensesSection(product),

                          // Quantity Section
                          if (product.licenceData.isNotEmpty)
                            _buildQuantitySection(),

                          SizedBox(height: 32.h),
                        ],
                      ),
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

  Widget _buildProducerInfoSection(ProducerBeatStoreItem product, String producerName, bool isAudioSupported) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Beat Name
          Text(
            product.name,
            style: TextStyle(
              color: Colors.white,
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8.h),

          // Producer Name
          Text(
            'By $producerName',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 4.h),

          // Category
          Text(
            product.categoryName,
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 14.sp,
            ),
          ),
          SizedBox(height: 12.h),

          // Price and Format Badges
          Row(
            children: [
              // Price Badge
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 6.h,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  '£${product.licenceData.isNotEmpty ? product.licenceData.first.price.toStringAsFixed(2) : '0.00'}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(width: 8.w),

              // Format Warning Badge if needed
              if (!isAudioSupported)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(8.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.3),
                        blurRadius: 3.r,
                        offset: Offset(0, 2.h),
                      ),
                    ],
                  ),
                  child: Text(
                    'EXTERNAL PLAYER REQUIRED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayButton(ProducerBeatStoreItem product, bool isAudioSupported) {
    return ElevatedButton(
      onPressed: () => _togglePlay(product),
      style: ElevatedButton.styleFrom(
        minimumSize: Size(double.infinity, 56.h),
        backgroundColor: isAudioSupported ? Colors.red : Colors.orange,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        elevation: 3,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_isLoading)
            SizedBox(
              width: 20.w,
              height: 20.h,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          else
            Icon(
              isAudioSupported
                  ? (_isPlaying ? Icons.pause : Icons.play_arrow)
                  : Icons.open_in_new,
              size: 24.w,
            ),
          SizedBox(width: 12.w),
          Text(
            isAudioSupported
                ? (_isPlaying ? 'PAUSE PREVIEW' : 'PLAY PREVIEW')
                : 'OPEN IN EXTERNAL PLAYER',
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildAddToCartButton(ProducerBeatStoreItem product) {
    return ElevatedButton(
      onPressed: () => _addToCart(product),
      style: ElevatedButton.styleFrom(
        minimumSize: Size(double.infinity, 56.h),
        backgroundColor: Colors.grey[800],
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        elevation: 3,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart, size: 24.w),
          SizedBox(width: 12.w),
          Text(
            'ADD TO CART',
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildBiographySection(String biography) {
    final plainText = _stripHtmlTags(biography).trim();
    if (plainText.isEmpty) return SizedBox();

    // Calculate if text needs expansion
    final textSpan = TextSpan(
      text: plainText,
      style: TextStyle(
        color: Colors.grey[300],
        fontSize: 14.sp,
        height: 1.5,
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      maxLines: 3,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: MediaQuery.of(context).size.width - 32.w);

    final needsExpansion = textPainter.didExceedMaxLines;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Description',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 12.h),

          Text(
            plainText,
            style: TextStyle(
              color: Colors.grey[300],
              fontSize: 15.sp,
              height: 1.5,
            ),
            textAlign: TextAlign.justify,
            maxLines: _isBiographyExpanded ? null : 3,
            overflow: _isBiographyExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
          ),

          if (needsExpansion)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _isBiographyExpanded = !_isBiographyExpanded;
                  });
                },
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size(50.w, 30.h),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _isBiographyExpanded ? 'Read Less' : 'Read More',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _stripHtmlTags(String htmlText) {
    return htmlText.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
  }

  Widget _buildLicensesSection(ProducerBeatStoreItem product) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Available Licenses',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 16.h),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: product.licenceData.length,
            separatorBuilder: (context, index) => SizedBox(height: 12.h),
            itemBuilder: (context, index) {
              final licence = product.licenceData[index];
              return GestureDetector(
                onTap: () => setState(() => _selectedLicenceId = licence.id),
                child: Container(
                  decoration: BoxDecoration(
                    color: _selectedLicenceId == licence.id
                        ? Colors.red.withOpacity(0.15)
                        : Colors.grey[800]!.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: _selectedLicenceId == licence.id
                          ? Colors.red.withOpacity(0.8)
                          : Colors.grey[700]!.withOpacity(0.5),
                      width: 1.5,
                    ),
                  ),
                  padding: EdgeInsets.all(16.w),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Selection Indicator
                      Container(
                        width: 20.w,
                        height: 20.w,
                        margin: EdgeInsets.only(top: 2.h),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedLicenceId == licence.id
                                ? Colors.red
                                : Colors.grey[600]!,
                            width: 2,
                          ),
                        ),
                        child: _selectedLicenceId == licence.id
                            ? Center(
                          child: Container(
                            width: 10.w,
                            height: 10.w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.red,
                            ),
                          ),
                        )
                            : null,
                      ),
                      SizedBox(width: 16.w),

                      // License Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  licence.name,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12.w,
                                    vertical: 6.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.8),
                                    borderRadius: BorderRadius.circular(20.r),
                                  ),
                                  child: Text(
                                    '£${licence.price.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10.h),
                            Container(
                              padding: EdgeInsets.all(12.w),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                licence.formattedUserRights,
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 13.sp,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuantitySection() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quantity',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey[800],
                    ),
                    padding: EdgeInsets.all(8.w),
                    child: Icon(Icons.remove, color: Colors.white, size: 24.w),
                  ),
                  onPressed: () => setState(() => _quantity = _quantity > 1 ? _quantity - 1 : 1),
                ),
                SizedBox(width: 24.w),
                Container(
                  width: 60.w,
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Center(
                    child: Text(
                      '$_quantity',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 24.w),
                IconButton(
                  icon: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red,
                    ),
                    padding: EdgeInsets.all(8.w),
                    child: Icon(Icons.add, color: Colors.white, size: 24.w),
                  ),
                  onPressed: () => setState(() => _quantity++),
                ),
              ],
            ),
          ),
        ],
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
              'Loading Beat Details...',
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
                'Failed to Load Beat',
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
                'Beat Not Found',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                'The beat you\'re looking for is no longer available.',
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
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Go Back',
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

    // Draw 5 animated bars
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
    // Different bars peak at different times for wave effect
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
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color;
  }
}