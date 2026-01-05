import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/nft_model.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class NFTsScreen extends StatefulWidget {
  const NFTsScreen({Key? key}) : super(key: key);

  @override
  State<NFTsScreen> createState() => _NFTsScreenState();
}

class _NFTsScreenState extends State<NFTsScreen> {
  late Future<NFTsResponse> _nftsFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true; // Toggle state for grid/list view

  @override
  void initState() {
    super.initState();
    _nftsFuture = _fetchNFTsWithRetry();
  }

  Future<NFTsResponse> _fetchNFTsWithRetry() async {
    try {
      return await _apiService.fetchNFTs();
    } catch (e) {
      debugPrint('Error fetching NFTs: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchNFTsWithRetry();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _nftsFuture = _fetchNFTsWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  Future<void> _launchExternalUrl(String url) async {
    try {
      final uri = Uri.parse(url);

      // Try direct launch first
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }

      // Fallback 1: Try platform default
      if (await launchUrl(uri, mode: LaunchMode.platformDefault)) {
        return;
      }

      // Fallback 2: Try Chrome specifically
      final chromeUri = Uri.parse(
          'googlechrome://navigate?url=${Uri.encodeComponent(url)}'
      );
      if (await canLaunchUrl(chromeUri)) {
        await launchUrl(chromeUri);
        return;
      }

      // Fallback 3: Try any browser
      final intentUri = Uri.parse('intent://${uri.host}${uri.path}#Intent;scheme=https;package=com.android.chrome;end');
      if (await canLaunchUrl(intentUri)) {
        await launchUrl(intentUri);
        return;
      }

      throw 'No browser available';
    } catch (e) {
      debugPrint('URL Launch Error: $e');
      // Last resort: Show dialog with instructions
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Browser Required', style: TextStyle(fontSize: 18.sp)),
          content: Text('Please install a web browser like Chrome to view this content.', style: TextStyle(fontSize: 14.sp)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK', style: TextStyle(fontSize: 14.sp)),
            ),
            TextButton(
              onPressed: () => launchUrl(Uri.parse('market://details?id=com.android.chrome')),
              child: Text('Install Chrome', style: TextStyle(fontSize: 14.sp)),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('NFTs', style: TextStyle(fontSize: 18.sp)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 24.w),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isGridView ? Icons.list : Icons.grid_view,
              color: Colors.white,
              size: 24.w,
            ),
            onPressed: _toggleView,
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white, size: 24.w),
            onPressed: _refreshData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: Colors.white,
        backgroundColor: Colors.black,
        child: FutureBuilder<NFTsResponse>(
          future: _nftsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              );
            }

            if (snapshot.hasError) {
              return _buildErrorState(snapshot.error!);
            }

            if (!snapshot.hasData || snapshot.data!.nfts.isEmpty) {
              return _buildEmptyState();
            }

            final headerImage = snapshot.data!.headerImage;

            return Column(
              children: [
                if (headerImage.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: Uri.tryParse(headerImage)?.hasAbsolutePath == true ? headerImage : '',
                    width: double.infinity,
                    height: 120.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 120.h,
                      color: Colors.grey[800],
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 120.h,
                      color: Colors.grey[800],
                      child: Image.asset(
                        'assets/icon/icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                Expanded(
                  child: _isGridView
                      ? _buildNFTsGrid(snapshot.data!.nfts)
                      : _buildNFTsList(snapshot.data!.nfts),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildNFTsGrid(List<NFT> nfts) {
    return Padding(
      padding: EdgeInsets.all(12.w),
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 12.h,
          childAspectRatio: 0.8,
        ),
        itemCount: nfts.length,
        itemBuilder: (context, index) {
          final nft = nfts[index];
          return _buildNFTCard(nft);
        },
      ),
    );
  }

  Widget _buildNFTsList(List<NFT> nfts) {
    return ListView.builder(
      padding: EdgeInsets.all(8.w),
      itemCount: nfts.length,
      itemBuilder: (context, index) {
        final nft = nfts[index];
        return _buildNFTListItem(nft, index);
      },
    );
  }

  Widget _buildNFTCard(NFT nft) {
    final hasValidImage =
        nft.image.isNotEmpty && Uri.tryParse(nft.image)?.hasAbsolutePath == true;

    return Card(
      color: Colors.grey[900],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: () => _launchExternalUrl(nft.link),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(12.r)),
                child: hasValidImage
                    ? CachedNetworkImage(
                  imageUrl: nft.image,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[800],
                    child: Center(
                      child: Icon(Icons.image, color: Colors.white, size: 32.w),
                    ),
                  ),
                  errorWidget: (context, url, error) => Image.asset(
                    'assets/icon/icon.png',
                    fit: BoxFit.cover,
                  ),
                )
                    : Image.asset(
                  'assets/icon/icon.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(12.w),
              child: Text(
                nft.name,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNFTListItem(NFT nft, int index) {
    final hasValidImage =
        nft.image.isNotEmpty && Uri.tryParse(nft.image)?.hasAbsolutePath == true;

    return Card(
      color: Colors.grey[900],
      margin: EdgeInsets.symmetric(vertical: 4.h),
      child: InkWell(
        onTap: () => _launchExternalUrl(nft.link),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              SizedBox(
                width: 24.w,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 14.sp,
                  ),
                ),
              ),
              SizedBox(width: 12.w),

              ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: hasValidImage
                    ? CachedNetworkImage(
                  imageUrl: nft.image,
                  width: 60.w,
                  height: 60.h,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    width: 60.w,
                    height: 60.h,
                    color: Colors.grey[800],
                    child: Icon(Icons.image, color: Colors.white, size: 24.w),
                  ),
                  errorWidget: (context, url, error) => Image.asset(
                    'assets/icon/icon.png',
                    width: 60.w,
                    height: 60.h,
                    fit: BoxFit.cover,
                  ),
                )
                    : Image.asset(
                  'assets/icon/icon.png',
                  width: 60.w,
                  height: 60.h,
                  fit: BoxFit.cover,
                ),
              ),
              SizedBox(width: 12.w),

              Expanded(
                child: Text(
                  nft.name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              IconButton(
                icon: Icon(Icons.open_in_new, color: Colors.white, size: 24.w),
                onPressed: () => _launchExternalUrl(nft.link),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(dynamic error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64.w, color: Colors.red),
          SizedBox(height: 16.h),
          Text(
            'Failed to load NFTs: ${error.toString()}',
            style: TextStyle(color: Colors.white, fontSize: 18.sp),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16.h),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.black,
              backgroundColor: Colors.white,
            ),
            onPressed: _refreshData,
            child: Text('Retry', style: TextStyle(fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported, size: 64.w, color: Colors.grey),
          SizedBox(height: 16.h),
          Text(
            'No NFTs available',
            style: TextStyle(color: Colors.white, fontSize: 18.sp),
          ),
          SizedBox(height: 16.h),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.black,
              backgroundColor: Colors.white,
            ),
            onPressed: _refreshData,
            child: Text('Refresh', style: TextStyle(fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }
}