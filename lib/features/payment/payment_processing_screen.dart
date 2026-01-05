import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/core/models/billing_address_model.dart';
import 'package:spyda_music/core/models/cart_model.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/services/cart_provider.dart';
import 'package:spyda_music/services/payment_service.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../payment/paypal_web_view.dart';
import 'order_confirmation_screen.dart';

class PaymentProcessingScreen extends StatefulWidget {
  final String paymentMethod;
  final Cart cart;
  final double totalAmount;
  final BillingAddress? billingAddress;
  final String? discountCode;
  final int? points;

  const PaymentProcessingScreen({
    Key? key,
    required this.paymentMethod,
    required this.cart,
    required this.totalAmount,
    this.billingAddress,
    this.discountCode,
    this.points,
  }) : super(key: key);

  @override
  _PaymentProcessingScreenState createState() => _PaymentProcessingScreenState();
}

class _PaymentProcessingScreenState extends State<PaymentProcessingScreen> {
  bool _isProcessing = false;
  String _statusMessage = 'Initializing payment...';
  String? _payPalOrderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startPaymentProcess();
    });
  }

  Future<void> _startPaymentProcess() async {
    if (widget.paymentMethod == 'paypal') {
      await _initiatePayPalPayment();
    }
  }

  Future<void> _initiatePayPalPayment() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Creating PayPal order...';
    });

    try {
      debugPrint('=== START PAYPAL PAYMENT PROCESS ===');
      debugPrint('Cart items: ${widget.cart.items.length}');
      debugPrint('Total amount: ${widget.totalAmount}');
      debugPrint('Discount code: ${widget.discountCode}');
      debugPrint('Points: ${widget.points}');

      // Determine address type
      final bool isBeatStoreOnly = PaymentService.isBeatStoreOnly(widget.cart);
      BillingAddress paypalAddress;

      if (isBeatStoreOnly) {
        debugPrint('Beat store only purchase - using digital address');
        paypalAddress = BillingAddress(
          firstName: 'Digital',
          lastName: 'Product',
          street: 'Digital Product',
          city: 'London',
          state: 'London',
          country: 'GB',
          phone: '0000000000',
          postalCode: 'SW1A1AA',
        );
      } else {
        if (widget.billingAddress == null) {
          throw Exception('Billing address is required for merchandise purchases');
        }
        paypalAddress = widget.billingAddress!;
      }

      setState(() {
        _statusMessage = 'Creating PayPal order...';
      });

      // Create PayPal order
      final orderResponse = await PaymentService.createPayPalOrder(
        context: context,
        cart: widget.cart,
        totalAmount: widget.totalAmount,
        billingAddress: paypalAddress,
      );

      if (orderResponse['success'] == true) {
        final orderId = orderResponse['order_id'];
        final approvalUrl = orderResponse['approval_url'];

        _payPalOrderId = orderId;

        debugPrint('PayPal order created: $orderId');
        debugPrint('Approval URL: $approvalUrl');

        // Show PayPal webview
        await _showPayPalWebView(orderId, approvalUrl);
      } else {
        throw Exception(orderResponse['message'] ?? 'Failed to create PayPal order');
      }
    } catch (e, stackTrace) {
      debugPrint('=== ERROR IN PAYPAL PAYMENT ===');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      _handleFailedPayment(e.toString());
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
      debugPrint('=== END PAYPAL PAYMENT PROCESS ===');
    }
  }

  Future<void> _showPayPalWebView(String orderId, String approvalUrl) async {
    setState(() {
      _statusMessage = 'Opening PayPal...';
    });

    await Future.delayed(const Duration(milliseconds: 500));

    final paymentSuccess = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => PayPalWebView(
          orderId: orderId,
          approvalUrl: approvalUrl,
          amount: widget.totalAmount,
          onPaymentComplete: (orderId, success) async {
            debugPrint('=== PAYPAL WEBVIEW COMPLETION CALLBACK ===');
            debugPrint('Order ID: $orderId');
            debugPrint('Success: $success');

            if (!success) {
              debugPrint('WebView indicated failure');
              return false;
            }

            // Use the enhanced completion handler
            return await PaymentService.handlePayPalWebViewCompletion(
              orderId,
              success,
              widget.cart,
              widget.totalAmount,
              widget.billingAddress ?? BillingAddress(
                firstName: 'Digital',
                lastName: 'Product',
                street: 'Digital Product',
                city: 'London',
                state: 'London',
                country: 'GB',
                phone: '0000000000',
                postalCode: 'SW1A1AA',
              ),
              discountCode: widget.discountCode,
              points: widget.points,
            );
          },
        ),
      ),
    );

    debugPrint('WebView returned: $paymentSuccess');

    if (paymentSuccess == true) {
      _handleSuccessfulPayment(orderId);
    } else {
      _handleFailedPayment('Payment was cancelled or failed');
    }
  }

  void _handleSuccessfulPayment(String orderId) {
    debugPrint('=== PAYMENT SUCCESSFUL ===');
    debugPrint('Order ID: $orderId');

    // Clear cart
    try {
      Provider.of<CartProvider>(context, listen: false).clearCart();
      debugPrint('Cart cleared successfully');
    } catch (e) {
      debugPrint('Error clearing cart: $e');
    }

    // Navigate to success screen
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(
            isSuccess: true,
            orderId: orderId,
            amount: widget.totalAmount,
          ),
        ),
      );
    }
  }

  void _handleFailedPayment(String error) {
    debugPrint('=== PAYMENT FAILED ===');
    debugPrint('Error: $error');

    final lowerError = error.toLowerCase();
    final isCancelled = lowerError.contains('cancelled') ||
        lowerError.contains('cancel') ||
        lowerError.contains('user cancelled');

    final userMessage = isCancelled ? 'Payment Cancelled' : 'Payment Failed';

    if (mounted) {
      setState(() {
        _isProcessing = false;
        _statusMessage = userMessage;
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(userMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'Processing Payment',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18.sp,
          ),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: 24.w),
          onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  children: [
                    if (_isProcessing) ...[
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                        strokeWidth: 3,
                      ),
                      SizedBox(height: 20.h),
                    ],
                    Text(
                      _statusMessage,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8.h),
                    if (_isProcessing)
                      Text(
                        'Please do not close this screen',
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 14.sp,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    if (!_isProcessing && _statusMessage.contains('Failed')) ...[
                      SizedBox(height: 20.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red[800],
                            padding: EdgeInsets.symmetric(vertical: 16.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            'GO BACK',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16.sp,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                          ),
                          onPressed: _isProcessing ? null : _startPaymentProcess,
                          child: Text(
                            'TRY AGAIN',
                            style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (!_isProcessing && _statusMessage.contains('Cancelled')) ...[
                      SizedBox(height: 20.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red[800],
                            padding: EdgeInsets.symmetric(vertical: 16.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            'GO BACK',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16.sp,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                          ),
                          onPressed: _isProcessing ? null : _startPaymentProcess,
                          child: Text(
                            'TRY AGAIN',
                            style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}