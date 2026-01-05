import 'package:flutter/material.dart';
import 'package:spyda_music/core/models/song_model.dart';
import 'package:spyda_music/core/models/cart_model.dart';
import 'package:spyda_music/core/models/billing_address_model.dart';
import 'package:spyda_music/services/payment_service.dart';
import 'package:spyda_music/features/payment/paypal_web_view.dart';

class SongPaymentService {
  // Process payment for a single song with REAL PayPal flow
  Future<SongPaymentResult> processSongPayment({
    required Song song,
    required BuildContext context,
  }) async {
    try {
      debugPrint('💰 Starting REAL payment process for: ${song.title}');

      // Create a cart with the song
      final cart = Cart(
        items: [
          CartItem(
            productId: int.parse(song.id),
            name: song.title,
            price: song.price,
            quantity: 1,
            productType: 'music_download',
            licenceId: 1, image: '',
          ),
        ],
      );

      // Create billing address for digital product
      final billingAddress = BillingAddress(
        firstName: 'Digital',
        lastName: 'Product',
        street: 'Digital Download',
        city: 'London',
        state: 'London',
        country: 'GB',
        phone: '0000000000',
        postalCode: 'SW1A1AA',
      );

      debugPrint('🛒 Created cart with ${cart.items.length} items');
      debugPrint('💰 Total amount: £${song.price}');

      // Use your existing PayPal integration - THIS SHOWS ACTUAL PAYPAL SCREEN
      final paymentResult = await PaymentService.createPayPalOrder(
        context: context,
        cart: cart,
        totalAmount: song.price,
        billingAddress: billingAddress,
      );

      debugPrint('📊 PayPal order creation result: ${paymentResult['success']}');

      if (paymentResult['success'] == true) {
        final orderId = paymentResult['order_id'];
        final approvalUrl = paymentResult['approval_url'];

        debugPrint('✅ PayPal order created: $orderId');
        debugPrint('🔗 Approval URL: $approvalUrl');

        // SHOW ACTUAL PAYPAL WEBVIEW
        final paymentSuccess = await _showPayPalWebView(
          context: context,
          orderId: orderId,
          approvalUrl: approvalUrl,
          amount: song.price,
          song: song,
        );

        if (paymentSuccess) {
          return SongPaymentResult(
            success: true,
            message: 'Payment successful',
            orderId: orderId,
          );
        } else {
          return SongPaymentResult(
            success: false,
            message: 'Payment was cancelled or failed',
          );
        }
      } else {
        return SongPaymentResult(
          success: false,
          message: paymentResult['message'] ?? 'Failed to create PayPal order',
        );
      }
    } catch (e) {
      debugPrint('❌ Song payment error: $e');
      return SongPaymentResult(
        success: false,
        message: 'Payment error: $e',
      );
    }
  }

  // Show actual PayPal webview for payment
  Future<bool> _showPayPalWebView({
    required BuildContext context,
    required String orderId,
    required String approvalUrl,
    required double amount,
    required Song song,
  }) async {
    try {
      debugPrint('🌐 Opening PayPal webview for payment...');

      final paymentSuccess = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => PayPalWebView(
            orderId: orderId,
            approvalUrl: approvalUrl,
            amount: amount,
            onPaymentComplete: (orderId, success) async {
              debugPrint('🎯 PayPal completion - Order: $orderId, Success: $success');

              if (success) {
                // Verify and capture payment
                final paymentVerified = await PaymentService.verifyAndCapturePayment(orderId);
                if (paymentVerified) {
                  debugPrint('✅ Payment verified and captured for song: ${song.title}');
                  return true;
                } else {
                  debugPrint('❌ Payment verification failed');
                  return false;
                }
              }
              return false;
            },
          ),
        ),
      );

      debugPrint('🔙 PayPal webview returned: $paymentSuccess');
      return paymentSuccess ?? false;
    } catch (e) {
      debugPrint('❌ PayPal webview error: $e');
      return false;
    }
  }
}

class SongPaymentResult {
  final bool success;
  final String message;
  final String? orderId;

  SongPaymentResult({
    required this.success,
    required this.message,
    this.orderId,
  });
}