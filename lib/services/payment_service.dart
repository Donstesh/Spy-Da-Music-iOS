import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:spyda_music/core/models/billing_address_model.dart';
import 'package:spyda_music/core/models/cart_model.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/package_model.dart';
import '../features/payment/paypal_web_view.dart';

class PaymentService {
  static Future<Map<String, dynamic>> createPayPalOrder({
    required BuildContext context,
    required Cart cart,
    required double totalAmount,
    required BillingAddress billingAddress,
    String returnUrl = 'https://spy-damusic.com/success',
    String cancelUrl = 'https://spy-damusic.com/cancel',
  }) async {
    try {
      debugPrint('=== CREATING PAYPAL ORDER ===');
      debugPrint('Cart items: ${cart.items.length}');
      debugPrint('Total amount: $totalAmount');

      // Prepare products for PayPal
      final List<Map<String, dynamic>> paypalProducts = [];

      for (final item in cart.items) {
        String productName = item.name.isNotEmpty ? item.name : 'Music Product';
        if (productName.length > 127) {
          productName = productName.substring(0, 124) + '...';
        }

        if (item.productType == 'beat') {
          paypalProducts.add({
            'productDetail': {
              'id': item.productId,
              'name': productName,
              'price': item.price,
            },
            'quantity': item.quantity,
            'totalPrice': item.totalPrice,
            'productType': 'digital',
            'licenceId': item.licenceId,
          });
        } else {
          paypalProducts.add({
            'productDetail': {
              'id': item.productId,
              'name': productName,
              'price': item.price,
            },
            'quantity': item.quantity,
            'totalPrice': item.totalPrice,
            'productType': item.productType ?? 'merchandise',
            if (item.size != null) 'size': item.size,
            if (item.color != null) 'color': item.color,
          });
        }
      }

      final shippingAddress = {
        'street': billingAddress.street,
        'city': billingAddress.city,
        'state': billingAddress.state,
        'country': billingAddress.country,
        'phone': billingAddress.phone,
        'postal_code': billingAddress.postalCode ?? 'SW1A1AA',
      };

      debugPrint('PayPal products: $paypalProducts');
      debugPrint('Shipping address: $shippingAddress');

      final response = await ApiService().createPayPalOrder(
        products: paypalProducts,
        shippingAddress: shippingAddress,
        returnUrl: returnUrl,
        cancelUrl: cancelUrl,
      );

      debugPrint('PayPal order creation response: $response');

      if (response['success'] == true) {
        return {
          'success': true,
          'data': response['data'],
          'order_id': response['data']['order_id'],
          'approval_url': response['data']['approval_url'],
        };
      } else {
        throw Exception(response['message'] ?? 'Failed to create PayPal order');
      }
    } catch (e, stackTrace) {
      debugPrint('Error creating PayPal order: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  static Future<bool> verifyPaymentStatus(String orderId) async {
    try {
      debugPrint('=== VERIFYING PAYMENT STATUS ===');
      debugPrint('Order ID: $orderId');

      final statusResponse = await ApiService().checkPaymentStatus(orderId);
      debugPrint('Status response: $statusResponse');

      if (statusResponse['success'] == true) {
        final status = statusResponse['data']['status'];
        debugPrint('Payment status: $status');

        return status == 'COMPLETED' || status == 'APPROVED';
      } else {
        debugPrint('Payment status check failed: ${statusResponse['message']}');
        return false;
      }
    } catch (e) {
      debugPrint('Error verifying payment status: $e');
      return false;
    }
  }

  static Future<bool> verifyAndCapturePayment(String orderId) async {
    try {
      debugPrint('=== VERIFYING AND CAPTURING PAYMENT ===');
      debugPrint('Order ID: $orderId');

      // First check the current status
      final statusResponse = await ApiService().checkPaymentStatus(orderId);
      debugPrint('Initial status check: $statusResponse');

      if (statusResponse['success'] == true) {
        final status = statusResponse['data']['status'];
        debugPrint('Current order status: $status');

        // If already completed, return true
        if (status == 'COMPLETED') {
          debugPrint('Order already completed');
          return true;
        }

        // If APPROVED, capture the payment
        if (status == 'APPROVED') {
          debugPrint('Order is APPROVED, attempting to capture...');

          final captureResponse = await ApiService().capturePayPalPayment(orderId);
          debugPrint('Capture response: $captureResponse');

          if (captureResponse['success'] == true) {
            final capturedStatus = captureResponse['data']['status'] ??
                captureResponse['data']['capture_status'];
            debugPrint('After capture status: $capturedStatus');

            return capturedStatus == 'COMPLETED';
          } else {
            debugPrint('Capture failed: ${captureResponse['message']}');
            return false;
          }
        }

        debugPrint('Order not in capturable state: $status');
        return false;
      } else {
        debugPrint('Status check failed: ${statusResponse['message']}');
        return false;
      }
    } catch (e) {
      debugPrint('Error verifying and capturing payment: $e');
      return false;
    }
  }

  static Future<bool> capturePayment(String orderId) async {
    try {
      debugPrint('=== CAPTURING PAYMENT ===');
      debugPrint('Order ID: $orderId');

      // Try capturing with retries
      for (int i = 0; i < 3; i++) {
        debugPrint('Capture attempt ${i + 1}');

        final captureResponse = await ApiService().capturePayPalPayment(orderId);
        debugPrint('Capture response: $captureResponse');

        if (captureResponse['success'] == true) {
          final status = captureResponse['data']['status'] ?? captureResponse['data']['capture_status'];
          debugPrint('Capture status: $status');

          if (status == 'COMPLETED') {
            debugPrint('Payment captured successfully');
            return true;
          } else if (status == 'PENDING') {
            debugPrint('Payment capture pending, waiting...');
            await Future.delayed(const Duration(seconds: 3));
            continue;
          }
        }

        // Wait before retry
        if (i < 2) {
          debugPrint('Capture failed, retrying in 2 seconds...');
          await Future.delayed(const Duration(seconds: 2));
        }
      }

      debugPrint('All capture attempts failed');
      return false;
    } catch (e) {
      debugPrint('Error capturing payment: $e');
      return false;
    }
  }

  // ENHANCED PAYMENT COMPLETION PROCESS
  static Future<Map<String, dynamic>> processPaymentCompletion({
    required String orderId,
    required Cart cart,
    required double totalAmount,
    required BillingAddress billingAddress,
    String? discountCode,
    int? points,
  }) async {
    try {
      debugPrint('=== PROCESSING PAYMENT COMPLETION ===');
      debugPrint('Order ID: $orderId');

      // Step 1: Verify and capture payment
      debugPrint('Step 1: Verifying and capturing payment...');
      final paymentCaptured = await verifyAndCapturePayment(orderId);

      if (!paymentCaptured) {
        throw Exception('Payment capture failed. Please try again.');
      }

      debugPrint('Step 1: Payment captured successfully');

      // Step 2: Prepare order items
      debugPrint('Step 2: Preparing order items...');
      final List<Map<String, dynamic>> orderItems = [];

      for (final item in cart.items) {
        if (item.productType == 'beat') {
          orderItems.add({
            'licence_id': item.licenceId,
            'beat_store_id': item.productId,
            'product_type': 'beat',
            'name': item.name,
            'price': item.price,
            'quantity': item.quantity,
            'total_price': item.totalPrice,
          });
        } else {
          orderItems.add({
            'product_id': item.productId,
            'name': item.name,
            'price': item.price,
            'quantity': item.quantity,
            'total_price': item.totalPrice,
            'product_type': item.productType,
            'size': item.size,
            'color': item.color,
          });
        }
      }

      // Step 3: Prepare shipping details
      final shippingDetails = {
        'street': billingAddress.street,
        'city': billingAddress.city,
        'state': billingAddress.state,
        'country': billingAddress.country,
        'phone': billingAddress.phone,
        'postal_code': billingAddress.postalCode,
        'mobile_no': billingAddress.phone,
      };

      debugPrint('Step 3: Recording purchase...');

      // Step 4: Record purchase based on product types
      final hasMerchandise = cart.items.any((item) => item.productType != 'beat');
      final hasBeatStore = cart.items.any((item) => item.productType == 'beat');

      Map<String, dynamic> purchaseResult = {};

      if (hasMerchandise && hasBeatStore) {
        // Mixed cart - process separately
        final merchandiseItems = orderItems.where((item) => item['product_type'] != 'beat').toList();
        final beatStoreItems = orderItems.where((item) => item['product_type'] == 'beat').toList();

        if (merchandiseItems.isNotEmpty) {
          debugPrint('Recording merchandise purchase...');
          purchaseResult = await ApiService().recordPurchase(
            paymentMethod: 'paypal',
            orderId: orderId,
            items: merchandiseItems,
            totalAmount: totalAmount,
            shippingDetails: shippingDetails,
            discountCode: discountCode,
            points: points,
            paymentId: orderId,
          );
        }

        if (beatStoreItems.isNotEmpty) {
          debugPrint('Recording beat store purchase...');
          purchaseResult = await ApiService().recordPurchase(
            paymentMethod: 'paypal',
            orderId: orderId,
            items: beatStoreItems,
            totalAmount: totalAmount,
            shippingDetails: shippingDetails,
            discountCode: discountCode,
            points: points,
            paymentId: orderId,
          );
        }
      } else {
        // Single type cart
        purchaseResult = await ApiService().recordPurchase(
          paymentMethod: 'paypal',
          orderId: orderId,
          items: orderItems,
          totalAmount: totalAmount,
          shippingDetails: shippingDetails,
          discountCode: discountCode,
          points: points,
          paymentId: orderId,
        );
      }

      debugPrint('Step 4: Purchase recorded successfully');
      debugPrint('Purchase result: $purchaseResult');

      return {
        'success': true,
        'message': 'Payment completed successfully',
        'order_id': orderId,
        'purchase_data': purchaseResult,
      };

    } catch (e, stackTrace) {
      debugPrint('=== PAYMENT COMPLETION ERROR ===');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');

      return {
        'success': false,
        'message': 'Payment completion failed: $e',
        'error': e.toString(),
      };
    }
  }

  // ENHANCED PAYPAL WEBVIEW HANDLER
  static Future<bool> handlePayPalWebViewCompletion(
      String orderId,
      bool webViewSuccess,
      Cart cart,
      double totalAmount,
      BillingAddress billingAddress, {
        String? discountCode,
        int? points,
      }) async {
    try {
      debugPrint('=== HANDLING PAYPAL WEBVIEW COMPLETION ===');
      debugPrint('Order ID: $orderId');
      debugPrint('WebView Success: $webViewSuccess');

      if (!webViewSuccess) {
        debugPrint('WebView indicated failure');
        return false;
      }

      // Wait a moment for PayPal to process
      debugPrint('Waiting for PayPal processing...');
      await Future.delayed(const Duration(seconds: 2));

      // Verify payment status first
      debugPrint('Verifying payment status...');
      final statusVerified = await verifyPaymentStatus(orderId);

      if (!statusVerified) {
        debugPrint('Payment status verification failed');
        return false;
      }

      debugPrint('Payment status verified successfully');

      // Process the complete payment
      final completionResult = await processPaymentCompletion(
        orderId: orderId,
        cart: cart,
        totalAmount: totalAmount,
        billingAddress: billingAddress,
        discountCode: discountCode,
        points: points,
      );

      debugPrint('Payment completion result: ${completionResult['success']}');

      return completionResult['success'] == true;

    } catch (e) {
      debugPrint('Error handling PayPal completion: $e');
      return false;
    }
  }

  // PACKAGE SUBSCRIPTION METHODS
  static Future<void> payWithPayPal({
    required BuildContext context,
    required Package package,
    String? discountCode,
  }) async {
    try {
      debugPrint('=== START PAYPAL PACKAGE SUBSCRIPTION ===');
      debugPrint('Package: ${package.title}');
      debugPrint('Amount: £${package.amount}');
      debugPrint('Discount code: $discountCode');

      await subscribeWithPayPal(
        context: context,
        package: package,
        discountCode: discountCode,
      );
    } catch (e, stackTrace) {
      debugPrint('=== PAYPAL SUBSCRIPTION ERROR ===');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      _handlePaymentError(context, e, stackTrace);
    }
  }

  static Future<void> subscribeWithPayPal({
    required BuildContext context,
    required Package package,
    String? discountCode,
  }) async {
    try {
      debugPrint('=== START PAYPAL SUBSCRIPTION FLOW ===');

      // Create PayPal order for subscription
      final orderResponse = await _createSubscriptionPayPalOrder(
        package: package,
        discountCode: discountCode,
      );

      if (orderResponse['success'] == true) {
        final orderId = orderResponse['data']['order_id'];
        final approvalUrl = orderResponse['data']['approval_url'];

        debugPrint('PayPal order created: $orderId');

        // Show PayPal webview
        final paymentSuccess = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (context) => PayPalWebView(
              orderId: orderId,
              approvalUrl: approvalUrl,
              amount: package.amount,
              onPaymentComplete: (orderId, success) async {
                return await handleSubscriptionCompletion(orderId, success, package, discountCode);
              },
            ),
          ),
        );

        if (paymentSuccess == true) {
          _showSubscriptionSuccess(context, package);
        } else {
          throw Exception('Payment was cancelled or failed');
        }
      } else {
        throw Exception(orderResponse['message'] ?? 'Failed to create PayPal order');
      }
    } catch (e) {
      debugPrint('Subscription flow error: $e');
      rethrow;
    }
  }

  static Future<bool> handleSubscriptionCompletion(
      String orderId,
      bool success,
      Package package,
      String? discountCode,
      ) async {
    if (!success) return false;

    try {
      debugPrint('Handling subscription completion for order: $orderId');

      // Verify and capture payment
      final paymentVerified = await verifyAndCapturePayment(orderId);
      if (!paymentVerified) {
        return false;
      }

      // Record subscription
      await _recordSubscription(
        package: package,
        orderId: orderId,
        discountCode: discountCode,
      );

      return true;
    } catch (e) {
      debugPrint('Subscription completion error: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> _createSubscriptionPayPalOrder({
    required Package package,
    String? discountCode,
  }) async {
    final products = [
      {
        'productDetail': {
          'id': package.id,
          'name': package.title,
          'price': package.amount,
        },
        'quantity': 1,
        'totalPrice': package.amount,
        'productType': 'subscription',
      }
    ];

    final shippingAddress = {
      'street': 'Digital Subscription',
      'city': 'Digital',
      'state': 'Digital',
      'country': 'GB',
      'phone': '0000000000',
      'postal_code': '00000',
    };

    final response = await ApiService().createPayPalOrder(
      products: products,
      shippingAddress: shippingAddress,
      returnUrl: 'https://spy-damusic.com/success',
      cancelUrl: 'https://spy-damusic.com/cancel',
    );

    return response;
  }

  static Future<void> _recordSubscription({
    required Package package,
    required String orderId,
    String? discountCode,
  }) async {
    final response = await ApiService().flutterSubscribe(
      packageId: package.id,
      orderId: orderId,
      discountCode: discountCode,
    );

    if (response['success'] != true) {
      throw Exception(response['message'] ?? 'Failed to record subscription');
    }
  }

  static void _showSubscriptionSuccess(BuildContext context, Package package) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.green.shade400, width: 2),
        ),
        title: Text(
          'Subscription Successful!',
          style: TextStyle(
            color: Colors.green.shade400,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Package: ${package.title}', style: TextStyle(color: Colors.white)),
            Text('Amount: £${package.amount.toStringAsFixed(2)}', style: TextStyle(color: Colors.white)),
            const SizedBox(height: 16),
            const Text(
              'Your subscription has been activated successfully!',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text(
              'Continue',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  static void _handlePaymentError(BuildContext context, dynamic e, StackTrace stackTrace) {
    String errorMessage = 'Payment failed. Please try again.';

    if (e.toString().contains('Already you purchased package')) {
      errorMessage = 'You already have an active subscription.';
      _showActiveSubscriptionDialog(context);
      return;
    } else if (e.toString().contains('Package not found')) {
      errorMessage = 'The selected package is no longer available.';
    } else if (e.toString().contains('discount code')) {
      errorMessage = 'The discount code is invalid or expired.';
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(errorMessage),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  static void _showActiveSubscriptionDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.orange.shade400, width: 2),
        ),
        title: Text(
          'Active Subscription',
          style: TextStyle(
            color: Colors.orange.shade400,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'You already have an active subscription. Please wait until your current subscription expires.',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text(
              'OK',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // Utility methods
  static bool isBeatStoreOnly(Cart cart) {
    return cart.items.every((item) => item.productType == 'beat');
  }

  static bool hasMerchandise(Cart cart) {
    return cart.items.any((item) => item.productType != 'beat');
  }
}