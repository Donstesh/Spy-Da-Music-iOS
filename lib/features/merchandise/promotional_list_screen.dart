import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/promotional_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'promotional_detail_screen.dart';

enum SortOption { nameAsc, nameDesc, dateAdded }

class PromotionalListScreen extends StatefulWidget {
  const PromotionalListScreen({Key? key}) : super(key: key);

  @override
  State<PromotionalListScreen> createState() => _PromotionalListScreenState();
}

class _PromotionalListScreenState extends State<PromotionalListScreen> {
  late Future<PromotionalResponse> _promotionalFuture;
  final ApiService _apiService = ApiService();
  bool _isGridView = true; // Toggle state for grid/list view
  SortOption _sortOption = SortOption.dateAdded;
  List<PromotionalProduct> _products = [];

  @override
  void initState() {
    super.initState();
    _promotionalFuture = _fetchPromotionalWithRetry();
  }

  Future<PromotionalResponse> _fetchPromotionalWithRetry() async {
    try {
      final response = await _apiService.fetchPromotionalList();
      _products = response.products;
      _sortProducts();
      return response;
    } catch (e) {
      debugPrint('Error fetching promotional items: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchPromotionalWithRetry();
    }
  }

  void _sortProducts() {
    switch (_sortOption) {
      case SortOption.nameAsc:
        _products.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case SortOption.nameDesc:
        _products.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        break;
      case SortOption.dateAdded:
      // Assuming newer products have higher IDs (adjust if your data is different)
        _products.sort((a, b) => b.id.compareTo(a.id));
        break;
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _promotionalFuture = _fetchPromotionalWithRetry();
    });
  }

  void _toggleView() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'Promotional Items',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          PopupMenuButton<SortOption>(
            icon: Icon(Icons.sort, color: Colors.white, size: 24.w),
            onSelected: (SortOption option) {
              setState(() {
                _sortOption = option;
                _sortProducts();
              });
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
              PopupMenuItem<SortOption>(
                value: SortOption.nameAsc,
                child: Text('Name (A-Z)', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.nameDesc,
                child: Text('Name (Z-A)', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.dateAdded,
                child: Text('Newest First', style: TextStyle(fontSize: 14.sp)),
              ),
            ],
          ),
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
        child: FutureBuilder<PromotionalResponse>(
          future: _promotionalFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              );
            }

            if (snapshot.hasError) {
              return _buildErrorState(snapshot.error!);
            }

            if (!snapshot.hasData || _products.isEmpty) {
              return _buildEmptyState();
            }

            final promotionalData = snapshot.data!;

            return Column(
              children: [
                if (promotionalData.headerImage.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: promotionalData.headerImage,
                    width: double.infinity,
                    height: 120.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 120.h,
                      color: Colors.grey[800],
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 120.h,
                      color: Colors.grey[800],
                    ),
                  ),
                Expanded(
                  child: _isGridView
                      ? _buildPromotionalGrid(_products)
                      : _buildPromotionalList(_products),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPromotionalGrid(List<PromotionalProduct> products) {
    return Padding(
      padding: EdgeInsets.all(12.w),
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 12.h,
          childAspectRatio: 0.8,
        ),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return _buildPromotionalCard(product);
        },
      ),
    );
  }

  Widget _buildPromotionalCard(PromotionalProduct product) {
    return Card(
      color: Colors.grey[900],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PromotionalDetailScreen(productId: product.id),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(12.r)),
                child: CachedNetworkImage(
                  imageUrl: product.image,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[800],
                    child: Center(
                      child: Icon(Icons.card_giftcard, color: Colors.white, size: 24.w),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[800],
                    child: Center(
                      child: Icon(Icons.error, color: Colors.white, size: 24.w),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(12.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromotionalList(List<PromotionalProduct> products) {
    return ListView.builder(
      padding: EdgeInsets.all(8.w),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _buildPromotionalListItem(product, index);
      },
    );
  }

  Widget _buildPromotionalListItem(PromotionalProduct product, int index) {
    return Card(
      color: Colors.grey[900],
      margin: EdgeInsets.symmetric(vertical: 4.h),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PromotionalDetailScreen(productId: product.id),
            ),
          );
        },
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
                child: CachedNetworkImage(
                  imageUrl: product.image,
                  width: 60.w,
                  height: 60.h,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    width: 60.w,
                    height: 60.h,
                    color: Colors.grey[800],
                    child: Icon(Icons.card_giftcard, color: Colors.white, size: 24.w),
                  ),
                  errorWidget: (context, url, error) => Container(
                    width: 60.w,
                    height: 60.h,
                    color: Colors.grey[800],
                    child: Icon(Icons.error, color: Colors.white, size: 24.w),
                  ),
                ),
              ),
              SizedBox(width: 12.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              IconButton(
                icon: Icon(Icons.info_outline, color: Colors.white, size: 24.w),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PromotionalDetailScreen(productId: product.id),
                    ),
                  );
                },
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
            'Failed to load promotional items: ${error.toString()}',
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
          Icon(Icons.card_giftcard, size: 64.w, color: Colors.grey),
          SizedBox(height: 16.h),
          Text(
            'No promotional items available',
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