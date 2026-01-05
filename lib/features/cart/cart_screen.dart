import 'package:flutter/material.dart' hide Card;
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/models/billing_address_model.dart';
import '../../core/models/cart_model.dart';
import '../../core/models/user_model.dart';
import '../../services/api_service.dart';
import '../../services/cart_provider.dart';
import '../../services/user_provider.dart';
import '../../services/paypal_payment.dart';
import '../payment/order_confirmation_screen.dart';
import '../payment/paypal_web_view.dart';
import '../payment/payment_processing_screen.dart';
import 'billing_address_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final cart = cartProvider.cart;
    final user = Provider.of<UserProvider>(context).user;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'Your Cart',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (cart.items.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete, size: 24.w),
              onPressed: cartProvider.clearCart,
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? Center(
        child: Text(
          'Your cart is empty',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
      )
          : Column(
        children: [
          // Products section - takes available space and scrolls independently
          Expanded(
            child: ListView.builder(
              itemCount: cart.items.length,
              itemBuilder: (context, index) {
                final item = cart.items[index];
                return _buildCartItem(item, index, context, cartProvider);
              },
            ),
          ),
          // Total section - fixed height that stays at bottom
          _buildTotalSection(cart, user, context),
        ],
      ),
    );
  }

  Widget _buildCartItem(CartItem item, int index, BuildContext context, CartProvider cartProvider) {
    // Create unique key based on product type
    final key = item.productType == 'beat'
        ? '${item.productId}_${item.licenceId}'
        : '${item.productId}_${item.size}_${item.color}';

    return Dismissible(
      key: Key(key),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 20.w),
        child: Icon(Icons.delete, color: Colors.white, size: 24.w),
      ),
      onDismissed: (_) => cartProvider.removeFromCart(index),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: CachedNetworkImage(
                  imageUrl: item.image,
                  width: 80.w,
                  height: 80.h,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[800],
                    child: Center(
                      child: Icon(
                        item.productType == 'beat' ? Icons.music_note : Icons.shopping_cart,
                        color: Colors.white,
                        size: 24.w,
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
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
                      item.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.productType == 'beat' && item.licenceName != null)
                      Padding(
                        padding: EdgeInsets.only(top: 4.h),
                        child: Text(
                          'Licence: ${item.licenceName}',
                          style: TextStyle(color: Colors.grey[400], fontSize: 12.sp),
                        ),
                      ),
                    if (item.size != null)
                      Padding(
                        padding: EdgeInsets.only(top: 4.h),
                        child: Text(
                          'Size: ${item.size}',
                          style: TextStyle(color: Colors.grey[400], fontSize: 12.sp),
                        ),
                      ),
                    if (item.color != null)
                      Padding(
                        padding: EdgeInsets.only(top: 2.h),
                        child: Text(
                          'Color: ${item.color}',
                          style: TextStyle(color: Colors.grey[400], fontSize: 12.sp),
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                children: [
                  Text(
                    '£${item.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.sp,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.remove, color: Colors.white, size: 20.w),
                        onPressed: () {
                          if (item.quantity > 1) {
                            cartProvider.updateQuantity(index, item.quantity - 1);
                          }
                        },
                      ),
                      Text(
                        '${item.quantity}',
                        style: TextStyle(color: Colors.white, fontSize: 14.sp),
                      ),
                      IconButton(
                        icon: Icon(Icons.add, color: Colors.white, size: 20.w),
                        onPressed: () {
                          cartProvider.updateQuantity(index, item.quantity + 1);
                        },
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

  Widget _buildTotalSection(Cart cart, User user, BuildContext context) {
    final subtotal = cart.items.fold(0.0, (sum, item) => sum + item.totalPrice);
    final totalPrice = subtotal;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.vertical(top: Radius.circular(12.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Items (${cart.itemCount})',
                  style: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
                ),
                Text(
                  '£${subtotal.toStringAsFixed(2)}',
                  style: TextStyle(color: Colors.white, fontSize: 14.sp),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18.sp,
                  ),
                ),
                Text(
                  '£${totalPrice.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18.sp,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            // Payment buttons with constrained height
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 50.h,
                maxHeight: 60.h,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    backgroundColor: Colors.blue[800],
                  ),
                  onPressed: () => _handlePayment(
                    context: context,
                    cart: cart,
                    subtotal: subtotal,
                    totalPrice: totalPrice,
                    paymentMethod: 'card',
                  ),
                  child: Text(
                    'PAY WITH CARD',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 50.h,
                maxHeight: 60.h,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    backgroundColor: Colors.red,
                  ),
                  onPressed: () => _handlePayment(
                    context: context,
                    cart: cart,
                    subtotal: subtotal,
                    totalPrice: totalPrice,
                    paymentMethod: 'paypal',
                  ),
                  child: Text(
                    'PAY WITH PAYPAL',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePayment({
    required BuildContext context,
    required Cart cart,
    required double subtotal,
    required double totalPrice,
    required String paymentMethod,
  }) {
    // Check if cart contains only beat store items
    final bool isBeatStoreOnly = cart.items.every((item) => item.productType == 'beat');
    final bool hasMerchandise = cart.items.any((item) => item.productType != 'beat');

    if (paymentMethod == 'card') {
      // Show card payment unavailable dialog
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
            side: BorderSide(color: Colors.grey[800]!, width: 1.w),
          ),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Card Payment Unavailable',
                  style: TextStyle(
                    color: Colors.orange[400],
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Card payments are currently being set up. Please use PayPal for now.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                  ),
                ),
                SizedBox(height: 20.h),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.blue[400],
                    ),
                    child: Text('OK', style: TextStyle(fontSize: 14.sp)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    // For PayPal payments
    if (hasMerchandise) {
      // If cart contains merchandise, navigate to billing address
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BillingAddressScreen(
            paymentMethod: paymentMethod,
            cart: cart,
            totalAmount: totalPrice,
          ),
        ),
      );
    } else if (isBeatStoreOnly) {
      // If cart contains only beat store items, go directly to payment processing
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentProcessingScreen(
            paymentMethod: paymentMethod,
            cart: cart,
            totalAmount: totalPrice,
            // For beat store only, billing address is optional
            billingAddress: null,
          ),
        ),
      );
    }
  }

  Future<void> _processBeatStorePayment({
    required BuildContext context,
    required Cart cart,
    required double subtotal,
    required double totalAmount,
    required String paymentMethod,
  }) async {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentProcessingScreen(
            paymentMethod: paymentMethod,
            cart: cart,
            totalAmount: totalAmount,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error processing payment: $e')),
      );
    }
  }

  Future<void> _processOrder({
    required BuildContext context,
    required String paymentMethod,
    required String paymentId,
    required Cart cart,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    required Map<String, dynamic> shippingDetails,
  }) async {
    try {
      await ApiService().recordPurchase(
        paymentMethod: paymentMethod,
        paymentId: paymentId,
        items: items,
        totalAmount: totalAmount,
        shippingDetails: shippingDetails, orderId: '',
      );
      Provider.of<CartProvider>(context, listen: false).clearCart();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(
            isSuccess: true,
            orderId: paymentId,
            amount: totalAmount,
          ),
        ),
      );
    } catch (e) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(
            isSuccess: false,
            orderId: paymentId,
            amount: totalAmount,
          ),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order processing failed: $e')),
      );
    }
  }
}