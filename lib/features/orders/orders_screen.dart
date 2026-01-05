import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/order_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'order_details_screen.dart';

enum OrderSortOption { newest, oldest, status }

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({Key? key}) : super(key: key);

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<OrdersResponse> _ordersFuture;
  final ApiService _apiService = ApiService();
  OrderSortOption _sortOption = OrderSortOption.newest;
  List<Order> _orders = [];

  @override
  void initState() {
    super.initState();
    _ordersFuture = _fetchOrdersWithRetry();
  }

  Future<OrdersResponse> _fetchOrdersWithRetry() async {
    try {
      final response = await _apiService.fetchOrdersList();
      _orders = response.orders;
      _sortOrders();
      return response;
    } catch (e) {
      debugPrint('Error fetching orders: $e');
      await Future.delayed(const Duration(seconds: 1));
      return _fetchOrdersWithRetry();
    }
  }

  void _sortOrders() {
    switch (_sortOption) {
      case OrderSortOption.newest:
        _orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case OrderSortOption.oldest:
        _orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case OrderSortOption.status:
        _orders.sort((a, b) => a.orderStatus.compareTo(b.orderStatus));
        break;
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _ordersFuture = _fetchOrdersWithRetry();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'My Orders',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          PopupMenuButton<OrderSortOption>(
            icon: Icon(Icons.sort, color: Colors.white, size: 24.w),
            onSelected: (OrderSortOption option) {
              setState(() {
                _sortOption = option;
                _sortOrders();
              });
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<OrderSortOption>>[
              PopupMenuItem<OrderSortOption>(
                value: OrderSortOption.newest,
                child: Text('Newest First', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<OrderSortOption>(
                value: OrderSortOption.oldest,
                child: Text('Oldest First', style: TextStyle(fontSize: 14.sp)),
              ),
              PopupMenuItem<OrderSortOption>(
                value: OrderSortOption.status,
                child: Text('By Status', style: TextStyle(fontSize: 14.sp)),
              ),
            ],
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
        child: FutureBuilder<OrdersResponse>(
          future: _ordersFuture,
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

            if (!snapshot.hasData || _orders.isEmpty) {
              return _buildEmptyState();
            }

            final ordersData = snapshot.data!;

            return Column(
              children: [
                if (ordersData.headerImage.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: ordersData.headerImage,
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
                  child: _buildOrdersList(_orders),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrdersList(List<Order> orders) {
    return ListView.builder(
      padding: EdgeInsets.all(8.w),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return _buildOrderCard(order);
      },
    );
  }

  Widget _buildOrderCard(Order order) {
    return Card(
      color: Colors.grey[900],
      margin: EdgeInsets.symmetric(vertical: 4.h, horizontal: 8.w),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderDetailsScreen(orderId: order.id),
            ),
          );
        },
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
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: order.statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: order.statusColor),
                    ),
                    child: Text(
                      order.orderStatus,
                      style: TextStyle(
                        color: order.statusColor,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                'Type: ${order.orderType}',
                style: TextStyle(color: Colors.grey, fontSize: 14.sp),
              ),
              SizedBox(height: 4.h),
              Text(
                'Amount: £${order.orderAmount.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Paid: ${order.orderPaid}',
                style: TextStyle(color: Colors.grey, fontSize: 14.sp),
              ),
              SizedBox(height: 8.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    order.formattedDate,
                    style: TextStyle(color: Colors.grey, fontSize: 14.sp),
                  ),
                  Row(
                    children: [
                      Text(
                        'View Details',
                        style: TextStyle(
                          color: Colors.blue[300],
                          fontWeight: FontWeight.w500,
                          fontSize: 14.sp,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.blue,
                        size: 12.w,
                      ),
                    ],
                  ),
                ],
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
            'Failed to load orders: ${error.toString()}',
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
          Icon(Icons.shopping_bag_outlined, size: 64.w, color: Colors.grey),
          SizedBox(height: 16.h),
          Text(
            'No orders found',
            style: TextStyle(color: Colors.white, fontSize: 18.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            'Your orders will appear here',
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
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