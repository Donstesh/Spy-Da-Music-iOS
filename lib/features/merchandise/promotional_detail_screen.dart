import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/promotional_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/models/cart_model.dart';
import '../../services/cart_provider.dart';

class PromotionalDetailScreen extends StatefulWidget {
  final int productId;

  const PromotionalDetailScreen({
    Key? key,
    required this.productId,
  }) : super(key: key);

  @override
  State<PromotionalDetailScreen> createState() => _PromotionalDetailScreenState();
}

class _PromotionalDetailScreenState extends State<PromotionalDetailScreen> {
  late Future<PromotionalProductDetail> _productFuture;
  final ApiService _apiService = ApiService();
  String? _selectedSize;
  String? _selectedColor;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _productFuture = _fetchProductDetail();
  }

  Future<PromotionalProductDetail> _fetchProductDetail() async {
    return await _apiService.fetchPromotionalDetail(widget.productId);
  }

  Future<void> _refreshData() async {
    setState(() {
      _productFuture = _fetchProductDetail();
    });
  }

  void _addToCart(PromotionalProductDetail product) {
    final cartItem = CartItem(
      productId: product.id,
      name: product.name,
      image: product.image,
      price: product.price,
      size: _selectedSize,
      color: _selectedColor,
      quantity: _quantity,
      productType: 'promotional',
    );

    Provider.of<CartProvider>(context, listen: false).addToCart(cartItem);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added to cart: ${product.name}'),
        action: SnackBarAction(
          label: 'View Cart',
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
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: FutureBuilder<PromotionalProductDetail>(
          future: _productFuture,
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              return Text(
                snapshot.data!.name,
                style: TextStyle(color: Colors.white, fontSize: 18.sp),
              );
            }
            return Text(
              'Loading...',
              style: TextStyle(color: Colors.white, fontSize: 18.sp),
            );
          },
        ),
      ),
      body: FutureBuilder<PromotionalProductDetail>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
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
                  Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 48.w,
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'Failed to load promotional item details',
                    style: TextStyle(color: Colors.white, fontSize: 16.sp),
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: _refreshData,
                    child: Text('Retry', style: TextStyle(fontSize: 14.sp)),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData) {
            return Center(
              child: Text(
                'No promotional item details available',
                style: TextStyle(color: Colors.white, fontSize: 16.sp),
              ),
            );
          }

          final product = snapshot.data!;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CachedNetworkImage(
                  imageUrl: product.image,
                  width: double.infinity,
                  height: 300.h,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 300.h,
                    color: Colors.grey[800],
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 300.h,
                    color: Colors.grey[800],
                    child: Icon(Icons.error, color: Colors.white, size: 24.w),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                        '£${product.price.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20.sp,
                        ),
                      ),
                      SizedBox(height: 16.h),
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
                        product.description.replaceAll(RegExp(r'<[^>]*>'), ''),
                        style: TextStyle(color: Colors.white, fontSize: 14.sp),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        product.longDescription.replaceAll(RegExp(r'<[^>]*>'), ''),
                        style: TextStyle(color: Colors.white, fontSize: 14.sp),
                      ),
                      SizedBox(height: 16.h),
                      if (product.sizes.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sizes',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Wrap(
                              spacing: 8.w,
                              children: product.sizes.map((size) {
                                return ChoiceChip(
                                  label: Text(size.value, style: TextStyle(fontSize: 12.sp)),
                                  selected: _selectedSize == size.value,
                                  onSelected: (selected) {
                                    setState(() {
                                      _selectedSize = selected ? size.value : null;
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      SizedBox(height: 16.h),
                      if (product.colors.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Colors',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Wrap(
                              spacing: 8.w,
                              children: product.colors.map((color) {
                                return ChoiceChip(
                                  label: Text(color.value, style: TextStyle(fontSize: 12.sp)),
                                  selected: _selectedColor == color.value,
                                  onSelected: (selected) {
                                    setState(() {
                                      _selectedColor = selected ? color.value : null;
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      SizedBox(height: 16.h),
                      Row(
                        children: [
                          Text(
                            'Quantity:',
                            style: TextStyle(color: Colors.white, fontSize: 14.sp),
                          ),
                          SizedBox(width: 16.w),
                          IconButton(
                            icon: Icon(Icons.remove, color: Colors.white, size: 20.w),
                            onPressed: () {
                              setState(() {
                                if (_quantity > 1) _quantity--;
                              });
                            },
                          ),
                          Text(
                            '$_quantity',
                            style: TextStyle(color: Colors.white, fontSize: 14.sp),
                          ),
                          IconButton(
                            icon: Icon(Icons.add, color: Colors.white, size: 20.w),
                            onPressed: () {
                              setState(() {
                                _quantity++;
                              });
                            },
                          ),
                        ],
                      ),
                      SizedBox(height: 24.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 16.h),
                            backgroundColor: Colors.red,
                          ),
                          onPressed: () => _addToCart(product),
                          child: Text(
                            'ADD TO CART',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}