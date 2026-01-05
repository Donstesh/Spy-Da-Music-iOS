import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/beat_store_response.dart';
import 'beat_store_detail_screen.dart';

class BeatStoreScreen extends StatefulWidget {
  const BeatStoreScreen({Key? key}) : super(key: key);

  @override
  _BeatStoreScreenState createState() => _BeatStoreScreenState();
}

class _BeatStoreScreenState extends State<BeatStoreScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<BeatStoreCategory>> _categoriesFuture;
  late Future<BeatStoreResponse> _productsResponseFuture;
  int? _selectedCategoryId;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    setState(() {
      _errorMessage = '';
    });
    _categoriesFuture = _apiService.fetchBeatStoreCategories();
    _productsResponseFuture = _fetchProducts();
  }

  Future<BeatStoreResponse> _fetchProducts() async {
    try {
      final response = await _apiService.fetchBeatStoreList(
        categoryId: _selectedCategoryId,
      );
      setState(() {
        _errorMessage = '';
      });
      return response;
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
      debugPrint('Error fetching products: $e');
      rethrow;
    }
  }

  void _filterByCategory(int? categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
      _errorMessage = '';
      _productsResponseFuture = _fetchProducts();
    });
  }

  Future<void> _refreshProducts() async {
    setState(() {
      _errorMessage = '';
      _productsResponseFuture = _fetchProducts();
    });
  }

  Future<void> _retryLoading() async {
    setState(() {
      _errorMessage = '';
      _loadInitialData();
    });
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Error', style: TextStyle(color: Colors.red, fontSize: 18.sp)),
        content: Text(message, style: TextStyle(fontSize: 14.sp)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('Beat Store', style: TextStyle(color: Colors.white, fontSize: 18.sp)),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, size: 24.w),
            onPressed: _retryLoading,
            tooltip: 'Refresh All',
          ),
        ],
      ),
      body: Column(
        children: [
          // Error Banner
          if (_errorMessage.isNotEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              color: Colors.red[900],
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.white, size: 20.w),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      _errorMessage,
                      style: TextStyle(color: Colors.white, fontSize: 12.sp),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.white, size: 16.w),
                    onPressed: () {
                      setState(() {
                        _errorMessage = '';
                      });
                    },
                  ),
                ],
              ),
            ),
          // Categories Section
          SizedBox(
            height: 120.h,
            child: FutureBuilder<List<BeatStoreCategory>>(
              future: _categoriesFuture,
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
                        Icon(Icons.error_outline, color: Colors.red, size: 24.w),
                        SizedBox(height: 8.h),
                        Text(
                          'Failed to load categories',
                          style: TextStyle(color: Colors.white, fontSize: 12.sp),
                        ),
                        SizedBox(height: 8.h),
                        ElevatedButton(
                          onPressed: _retryLoading,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                          ),
                          child: Text('Retry', style: TextStyle(fontSize: 12.sp)),
                        ),
                      ],
                    ),
                  );
                }

                final categories = snapshot.data ?? [];

                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: EdgeInsets.all(8.w),
                        child: GestureDetector(
                          onTap: () => _filterByCategory(null),
                          child: Container(
                            width: 100.w,
                            decoration: BoxDecoration(
                              color: _selectedCategoryId == null
                                  ? Colors.red.withOpacity(0.8)
                                  : Colors.grey[800]!.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.all_inclusive,
                                    color: Colors.white, size: 40.w),
                                SizedBox(height: 8.h),
                                Text('All',
                                    style: TextStyle(color: Colors.white, fontSize: 14.sp)),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    final category = categories[index - 1];
                    return Padding(
                      padding: EdgeInsets.all(8.w),
                      child: GestureDetector(
                        onTap: () => _filterByCategory(category.id),
                        child: Container(
                          width: 100.w,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8.r),
                            border: _selectedCategoryId == category.id
                                ? Border.all(color: Colors.red, width: 2.w)
                                : null,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8.r),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CachedNetworkImage(
                                  imageUrl: category.image,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: Colors.grey[800],
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: Colors.grey[800],
                                    child: Icon(Icons.music_note,
                                        color: Colors.white, size: 24.w),
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withOpacity(0.7),
                                      ],
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Padding(
                                    padding: EdgeInsets.all(8.w),
                                    child: Text(
                                      category.name,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.sp,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Products Section
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshProducts,
              child: FutureBuilder<BeatStoreResponse>(
                future: _productsResponseFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                          SizedBox(height: 16.h),
                          Text(
                            'Loading beats...',
                            style: TextStyle(color: Colors.white, fontSize: 14.sp),
                          ),
                        ],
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
                            'Failed to load beats',
                            style: TextStyle(color: Colors.white, fontSize: 16.sp),
                          ),
                          SizedBox(height: 8.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 32.w),
                            child: Text(
                              'Error: ${snapshot.error}',
                              style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(height: 16.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton(
                                onPressed: _retryLoading,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                child: Text('Retry All', style: TextStyle(fontSize: 14.sp)),
                              ),
                              SizedBox(width: 16.w),
                              ElevatedButton(
                                onPressed: _refreshProducts,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                ),
                                child: Text('Retry Beats', style: TextStyle(fontSize: 14.sp)),
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          TextButton(
                            onPressed: () => _showErrorDialog(snapshot.error.toString()),
                            child: Text(
                              'View Full Error',
                              style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.music_off, color: Colors.grey, size: 48.w),
                          SizedBox(height: 16.h),
                          Text(
                            'No data available',
                            style: TextStyle(color: Colors.white, fontSize: 16.sp),
                          ),
                        ],
                      ),
                    );
                  }

                  final response = snapshot.data!;
                  final products = response.product.data;

                  if (products.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.music_off, color: Colors.grey, size: 48.w),
                          SizedBox(height: 16.h),
                          Text(
                            'No beats found',
                            style: TextStyle(color: Colors.white, fontSize: 16.sp),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            'Try selecting a different category',
                            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
                          ),
                        ],
                      ),
                    );
                  }

                  return GridView.builder(
                    padding: EdgeInsets.all(8.w),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.8,
                      crossAxisSpacing: 8.w,
                      mainAxisSpacing: 8.h,
                    ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => BeatStoreDetailScreen(
                                productId: product.id,
                              ),
                            ),
                          );
                        },
                        child: Card(
                          color: Colors.grey[900],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(8.r)),
                                  child: CachedNetworkImage(
                                    imageUrl: product.image,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(
                                      color: Colors.grey[800],
                                    ),
                                    errorWidget: (context, url, error) =>
                                        Container(
                                          color: Colors.grey[800],
                                          child: Icon(Icons.error,
                                              color: Colors.white, size: 24.w),
                                        ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.all(8.w),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.sp,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      product.categoryName,
                                      style: TextStyle(
                                          color: Colors.grey[400], fontSize: 12.sp),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      'From £${product.licences.isNotEmpty ? product.licences.first.price.toStringAsFixed(2) : '0.00'}',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.sp,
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
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}