import 'package:flutter/material.dart';
import 'dart:convert';

class OrdersResponse {
  final List<Order> orders;
  final String headerImage;

  OrdersResponse({
    required this.orders,
    required this.headerImage,
  });

  factory OrdersResponse.fromJson(Map<String, dynamic> json) {
    return OrdersResponse(
      orders: (json['orders'] as List)
          .map((orderJson) => Order.fromJson(orderJson))
          .toList(),
      headerImage: json['header_image'] ?? '',
    );
  }
}

class Order {
  final int id;
  final String orderType;
  final double orderAmount;
  final String orderPaid;
  final String orderStatus;
  final DateTime createdAt;

  Order({
    required this.id,
    required this.orderType,
    required this.orderAmount,
    required this.orderPaid,
    required this.orderStatus,
    required this.createdAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: (json['id'] as num).toInt(),
      orderType: json['order_type'] ?? '',
      orderAmount: (json['order_amount'] as num).toDouble(),
      orderPaid: json['order_paid'] ?? '',
      orderStatus: json['order_status'] ?? '',
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toString()),
    );
  }

  String get formattedDate {
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  Color get statusColor {
    switch (orderStatus.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

class OrderDetailResponse {
  final OrderDetail order;
  final List<OrderDetailItem> orderDetails;
  final OrderAddress orderAddress;
  final String headerImage;

  OrderDetailResponse({
    required this.order,
    required this.orderDetails,
    required this.orderAddress,
    required this.headerImage,
  });

  factory OrderDetailResponse.fromJson(Map<String, dynamic> json) {
    return OrderDetailResponse(
      order: OrderDetail.fromJson(json['order']),
      orderDetails: (json['order_details'] as List)
          .map((detailJson) => OrderDetailItem.fromJson(detailJson))
          .toList(),
      orderAddress: OrderAddress.fromJson(json['order_address'] ?? {}),
      headerImage: json['header_image'] ?? '',
    );
  }
}

class OrderDetail {
  final int id;
  final String orderType;
  final double orderAmount;
  final String orderPaid;
  final String orderStatus;
  final DateTime createdAt;

  OrderDetail({
    required this.id,
    required this.orderType,
    required this.orderAmount,
    required this.orderPaid,
    required this.orderStatus,
    required this.createdAt,
  });

  factory OrderDetail.fromJson(Map<String, dynamic> json) {
    return OrderDetail(
      id: json['id'] ?? 0,
      orderType: json['order_type'] ?? '',
      orderAmount: (json['order_amount'] as num).toDouble(),
      orderPaid: json['order_paid'] ?? '',
      orderStatus: json['order_status'] ?? '',
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toString()),
    );
  }

  String get formattedDate {
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  Color get statusColor {
    switch (orderStatus.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

class OrderDetailItem {
  final int productId;
  final double productPrice;
  final int productQty;
  final double productTotalPrice;
  final ProductDetail? productDetail;
  final SubscriptionPackage? subscriptionPackage;

  OrderDetailItem({
    required this.productId,
    required this.productPrice,
    required this.productQty,
    required this.productTotalPrice,
    this.productDetail,
    this.subscriptionPackage,
  });

  factory OrderDetailItem.fromJson(Map<String, dynamic> json) {
    // Handle the product_detail field which can be a String (JSON) or Map
    Map<String, dynamic> productDetailData;
    if (json['product_detail'] is String) {
      try {
        productDetailData = jsonDecode(json['product_detail']);
      } catch (e) {
        productDetailData = {};
      }
    } else {
      productDetailData = json['product_detail'] ?? {};
    }

    // Check if this is a subscription or product order
    final bool isSubscription = productDetailData.containsKey('package');
    final bool isProduct = productDetailData.containsKey('product');

    return OrderDetailItem(
      productId: json['product_id'] ?? 0,
      productPrice: double.tryParse(json['product_price']?.toString() ?? '0') ?? 0.0,
      productQty: json['product_qty'] ?? 0,
      productTotalPrice: double.tryParse(json['product_total_price']?.toString() ?? '0') ?? 0.0,
      productDetail: isProduct ? ProductDetail.fromJson(productDetailData) : null,
      subscriptionPackage: isSubscription ? SubscriptionPackage.fromJson(productDetailData['package']) : null,
    );
  }

  // Helper method to get display name
  String get displayName {
    if (subscriptionPackage != null) {
      return subscriptionPackage!.title;
    } else if (productDetail != null) {
      return productDetail!.product.name;
    }
    return 'Product #$productId';
  }

  // Helper method to get description
  String get description {
    if (subscriptionPackage != null) {
      // Remove HTML tags from description
      return subscriptionPackage!.description.replaceAll(RegExp(r'<[^>]*>'), '');
    } else if (productDetail != null) {
      return '${productDetail!.product.productType}';
    }
    return '';
  }
}

class SubscriptionPackage {
  final int id;
  final String title;
  final double amount;
  final String description;
  final String timePeriod;
  final String timePeriodType;

  SubscriptionPackage({
    required this.id,
    required this.title,
    required this.amount,
    required this.description,
    required this.timePeriod,
    required this.timePeriodType,
  });

  factory SubscriptionPackage.fromJson(Map<String, dynamic> json) {
    return SubscriptionPackage(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      description: json['description'] ?? '',
      timePeriod: json['time_period'] ?? '',
      timePeriodType: json['time_period_type'] ?? '',
    );
  }
}

class ProductDetail {
  final Product product;
  final String size;
  final String color;

  ProductDetail({
    required this.product,
    required this.size,
    required this.color,
  });

  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    return ProductDetail(
      product: Product.fromJson(json['product'] ?? {}),
      size: json['size'] ?? '',
      color: json['color'] ?? '',
    );
  }
}

class Product {
  final int id;
  final String name;
  final String productType;
  final double price;

  Product({
    required this.id,
    required this.name,
    required this.productType,
    required this.price,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      productType: json['product_type'] ?? '',
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
    );
  }
}

class OrderAddress {
  final String address1;
  final String state;
  final String city;
  final String country;
  final String contactNo;

  OrderAddress({
    required this.address1,
    required this.state,
    required this.city,
    required this.country,
    required this.contactNo,
  });

  factory OrderAddress.fromJson(Map<String, dynamic> json) {
    return OrderAddress(
      address1: json['address_1'] ?? '',
      state: json['state'] ?? '',
      city: json['city'] ?? '',
      country: json['country'] ?? '',
      contactNo: json['contact_no'] ?? '',
    );
  }

  bool get hasAddress {
    return address1.isNotEmpty ||
        state.isNotEmpty ||
        city.isNotEmpty ||
        country.isNotEmpty ||
        contactNo.isNotEmpty;
  }
}