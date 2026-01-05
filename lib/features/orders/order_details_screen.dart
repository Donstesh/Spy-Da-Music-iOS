import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/order_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class OrderDetailsScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late Future<OrderDetailResponse> _orderDetailFuture;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _orderDetailFuture = _fetchOrderDetail();
  }

  Future<OrderDetailResponse> _fetchOrderDetail() async {
    return await _apiService.fetchOrderDetail(widget.orderId);
  }

  Future<void> _refreshData() async {
    setState(() {
      _orderDetailFuture = _fetchOrderDetail();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Order #${widget.orderId}',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white, size: 24.w),
            onPressed: _refreshData,
          ),
        ],
      ),
      body: FutureBuilder<OrderDetailResponse>(
        future: _orderDetailFuture,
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
                    'Failed to load order details',
                    style: TextStyle(color: Colors.white, fontSize: 16.sp),
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    onPressed: _refreshData,
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.black,
                      backgroundColor: Colors.white,
                    ),
                    child: Text('Retry', style: TextStyle(fontSize: 14.sp)),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData) {
            return Center(
              child: Text(
                'No order details available',
                style: TextStyle(color: Colors.white, fontSize: 16.sp),
              ),
            );
          }

          final orderDetailResponse = snapshot.data!;
          final order = orderDetailResponse.order;
          final orderDetails = orderDetailResponse.orderDetails;
          final orderAddress = orderDetailResponse.orderAddress;

          return Column(
            children: [
              if (orderDetailResponse.headerImage.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: orderDetailResponse.headerImage,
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
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(16.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Order Summary Card
                        Card(
                          color: Colors.grey[900],
                          child: Padding(
                            padding: EdgeInsets.all(16.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Order #${order.id}',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 20.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                                      decoration: BoxDecoration(
                                        color: order.statusColor.withAlpha(51),
                                        borderRadius: BorderRadius.circular(12.r),
                                        border: Border.all(color: order.statusColor),
                                      ),
                                      child: Text(
                                        order.orderStatus,
                                        style: TextStyle(
                                          color: order.statusColor,
                                          fontSize: 14.sp,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 12.h),
                                _buildDetailRow('Order Type', order.orderType),
                                _buildDetailRow('Total Amount', '£${order.orderAmount.toStringAsFixed(2)}'),
                                _buildDetailRow('Payment Status', order.orderPaid),
                                _buildDetailRow('Order Date', order.formattedDate),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: 16.h),

                        // Order Items
                        if (orderDetails.isNotEmpty)
                          Card(
                            color: Colors.grey[900],
                            child: Padding(
                              padding: EdgeInsets.all(16.w),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Order Items',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 12.h),
                                  ...orderDetails.map((item) => _buildOrderItem(item)),
                                ],
                              ),
                            ),
                          )
                        else
                          Card(
                            color: Colors.grey[900],
                            child: Padding(
                              padding: EdgeInsets.all(16.w),
                              child: Text(
                                'No items found in this order',
                                style: TextStyle(color: Colors.white, fontSize: 14.sp),
                              ),
                            ),
                          ),

                        SizedBox(height: 16.h),

                        // Shipping Address - Only show if address exists
                        if (orderAddress.hasAddress)
                          Card(
                            color: Colors.grey[900],
                            child: Padding(
                              padding: EdgeInsets.all(16.w),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Shipping Address',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 12.h),
                                  _buildAddress(orderAddress),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
          Text(
            value,
            style: TextStyle(color: Colors.white, fontSize: 14.sp),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(OrderDetailItem item) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        children: [
          // Different icons for subscription vs product
          Container(
            width: 60.w,
            height: 60.h,
            decoration: BoxDecoration(
              color: Colors.grey[700],
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(
              item.subscriptionPackage != null ? Icons.subscriptions : Icons.shopping_bag,
              color: Colors.white,
              size: 24.w,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Display name
                Text(
                  item.displayName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                // Description
                if (item.description.isNotEmpty) ...[
                  SizedBox(height: 4.h),
                  Text(
                    item.description,
                    style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                // Quantity
                SizedBox(height: 4.h),
                Text(
                  'Quantity: ${item.productQty}',
                  style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                ),

                // Size and Color (only for products)
                if (item.productDetail != null) ...[
                  if (item.productDetail!.size.isNotEmpty)
                    Text(
                      'Size: ${item.productDetail!.size}',
                      style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                    ),
                  if (item.productDetail!.color.isNotEmpty)
                    Text(
                      'Color: ${item.productDetail!.color}',
                      style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                    ),
                ],

                // Subscription details (only for subscriptions)
                if (item.subscriptionPackage != null) ...[
                  Text(
                    'Duration: ${item.subscriptionPackage!.timePeriod} ${item.subscriptionPackage!.timePeriodType}',
                    style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                  ),
                ],

                // Price information
                SizedBox(height: 4.h),
                Text(
                  'Price: £${item.productPrice.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.sp,
                  ),
                ),
                Text(
                  'Total: £${item.productTotalPrice.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.sp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddress(OrderAddress address) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 8.h),
        if (address.address1.isNotEmpty)
          Text(
            address.address1,
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
        if (address.city.isNotEmpty || address.state.isNotEmpty)
          Text(
            '${address.city}${address.city.isNotEmpty && address.state.isNotEmpty ? ', ' : ''}${address.state}',
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
        if (address.country.isNotEmpty)
          Text(
            address.country,
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
        SizedBox(height: 8.h),
        if (address.contactNo.isNotEmpty)
          Text(
            'Contact: ${address.contactNo}',
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
      ],
    );
  }
}