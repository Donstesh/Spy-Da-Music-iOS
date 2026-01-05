import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'dart:async';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PayPalWebView extends StatefulWidget {
  final String orderId;
  final String approvalUrl;
  final double amount;
  final Future<bool> Function(String, bool) onPaymentComplete;

  const PayPalWebView({
    Key? key,
    required this.orderId,
    required this.approvalUrl,
    required this.amount,
    required this.onPaymentComplete,
  }) : super(key: key);

  @override
  _PayPalWebViewState createState() => _PayPalWebViewState();
}

class _PayPalWebViewState extends State<PayPalWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _paymentCompleted = false;
  bool _hasError = false;
  Timer? _timeoutTimer;
  String? _currentUrl;
  bool _isProcessingPayment = false; // NEW: Track if we're processing payment

  // Success patterns - looking for PayPal return URLs
  static const _successPatterns = [
    '/success',
    'status=approved',
    'payerid=',
    'ba_token=',
  ];

  // Cancel patterns
  static const _cancelPatterns = [
    '/cancel',
    'cancelled=true',
  ];

  @override
  void initState() {
    super.initState();
    _initializeWebViewController();
  }

  void _initializeWebViewController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            debugPrint('WebView loading: $progress%');
          },
          onPageStarted: (String url) {
            debugPrint('Page started: $url');
            if (mounted) {
              setState(() {
                _isLoading = true;
                _hasError = false;
                _currentUrl = url;
              });
            }

            // Check URL immediately when page starts
            _checkUrl(url);
          },
          onPageFinished: (String url) {
            debugPrint('Page finished: $url');
            if (mounted) {
              setState(() {
                _isLoading = false;
                _currentUrl = url;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            // Only handle critical errors
            if (_isCriticalError(error)) {
              debugPrint('Critical Error: ${error.errorCode} - ${error.description}');
              if (mounted && !_paymentCompleted) {
                _showError('Failed to load PayPal. Please check your connection.');
              }
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            debugPrint('Navigation request: ${request.url}');

            // Check if this is a success/cancel URL
            if (_shouldProcessPayment(request.url)) {
              debugPrint('🎯 DETECTED PAYMENT COMPLETION URL');
              // Show processing overlay immediately
              if (mounted) {
                setState(() {
                  _isProcessingPayment = true;
                  _isLoading = true;
                });
              }
              // Process the payment
              _checkUrl(request.url);
            }

            // Allow all navigation
            return NavigationDecision.navigate;
          },
        ),
      );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPayPalUrl();
    });

    // 5 minute timeout
    _timeoutTimer = Timer(const Duration(minutes: 5), () {
      if (!_paymentCompleted && mounted) {
        _completePayment(false, errorMessage: 'Payment timeout. Please try again.');
      }
    });
  }

  // NEW METHOD: Check if we should process payment for this URL
  bool _shouldProcessPayment(String url) {
    if (_paymentCompleted) return false;

    final lowerUrl = url.toLowerCase();

    // Don't process PayPal internal URLs
    if (lowerUrl.contains('paypal.com') ||
        lowerUrl.contains('paypalobjects.com')) {
      return false;
    }

    // Process if it's your return/cancel URLs
    if (lowerUrl.contains('spy-damusic.com/success') ||
        lowerUrl.contains('spy-damusic.com/cancel')) {
      return true;
    }

    // Process if URL has payment tokens (not from PayPal domain)
    final uri = Uri.tryParse(url);
    if (uri != null) {
      final hasToken = uri.queryParameters.containsKey('token') ||
          uri.queryParameters.containsKey('ba_token');
      final hasPayerId = uri.queryParameters.containsKey('PayerID');

      if (hasToken || hasPayerId) {
        return true;
      }
    }

    return false;
  }

  void _checkUrl(String url) {
    if (_paymentCompleted) return;

    final lowerUrl = url.toLowerCase();
    debugPrint('Checking URL: $lowerUrl');

    // Check for success - PayPal typically redirects to your return URL with token/PayerID
    if (_isSuccessUrl(lowerUrl)) {
      debugPrint('✅ SUCCESS URL DETECTED: $url');

      // Extract token/PayerID if available
      final uri = Uri.tryParse(url);
      String? paymentToken;

      if (uri != null) {
        paymentToken = uri.queryParameters['token'] ??
            uri.queryParameters['PayerID'] ??
            uri.queryParameters['paymentId'] ??
            widget.orderId;
      }

      // Immediate completion - no delay needed since we blocked navigation
      if (!_paymentCompleted && mounted) {
        _completePayment(true, token: paymentToken);
      }
      return;
    }

    // Check for cancel
    if (_isCancelUrl(lowerUrl)) {
      debugPrint('❌ CANCEL URL DETECTED: $url');
      _completePayment(false, errorMessage: 'Payment was cancelled');
      return;
    }
  }

  bool _isSuccessUrl(String url) {
    final lowerUrl = url.toLowerCase();

    // Check if we're back at your return URL
    if (lowerUrl.contains('spy-damusic.com/success')) {
      return true;
    }

    // Check for PayPal's success indicators
    final uri = Uri.tryParse(url);
    if (uri != null) {
      // If we have token AND PayerID, it's typically a success
      final hasToken = uri.queryParameters.containsKey('token') ||
          uri.queryParameters.containsKey('ba_token');
      final hasPayerId = uri.queryParameters.containsKey('PayerID');

      // Only consider it success if it's NOT a PayPal URL
      // (PayPal internal URLs can have tokens too)
      if ((hasToken || hasPayerId) && !lowerUrl.contains('paypal.com')) {
        return true;
      }
    }

    return false;
  }

  bool _isCancelUrl(String url) {
    final lowerUrl = url.toLowerCase();

    // Check if we're at your cancel URL
    if (lowerUrl.contains('spy-damusic.com/cancel')) {
      return true;
    }

    // Check cancel patterns
    for (final pattern in _cancelPatterns) {
      if (lowerUrl.contains(pattern)) {
        return true;
      }
    }

    return false;
  }

  bool _isCriticalError(WebResourceError error) {
    // Only consider these as critical
    final criticalCodes = [-2, -6]; // CONNECTION_FAILED, FILE_NOT_FOUND
    return criticalCodes.contains(error.errorCode);
  }

  void _completePayment(bool isSuccess, {String? token, String? errorMessage}) {
    if (_paymentCompleted) return;

    _paymentCompleted = true;
    _timeoutTimer?.cancel();

    debugPrint('=== COMPLETING PAYMENT ===');
    debugPrint('Success: $isSuccess');
    debugPrint('Token: $token');
    debugPrint('Order ID: ${widget.orderId}');

    if (mounted) {
      setState(() => _isLoading = true);
    }

    final orderId = token ?? widget.orderId;

    widget.onPaymentComplete(orderId, isSuccess).then((success) {
      debugPrint('Payment completion result: $success');
      if (mounted) {
        Navigator.of(context).pop(success);
      }
    }).catchError((error) {
      debugPrint('Payment processing error: $error');
      if (mounted) {
        Navigator.of(context).pop(false);
      }
    });
  }

  Future<void> _loadPayPalUrl() async {
    try {
      debugPrint('Loading PayPal URL: ${widget.approvalUrl}');

      await _controller.loadRequest(
        Uri.parse(widget.approvalUrl),
      );
    } catch (e) {
      debugPrint('Error loading PayPal URL: $e');
      if (mounted && !_paymentCompleted) {
        _showError('Failed to load PayPal. Please try again.');
      }
    }
  }

  void _showError(String error) {
    if (_paymentCompleted || !mounted) return;

    debugPrint('Error: $error');

    setState(() {
      _hasError = true;
      _isLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Retry',
          textColor: Colors.white,
          onPressed: _reloadWebView,
        ),
      ),
    );
  }

  void _reloadWebView() {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    _loadPayPalUrl();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop && !_paymentCompleted && mounted) {
          _showCancelDialog();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'PayPal Checkout',
            style: TextStyle(fontSize: 18.sp),
          ),
          leading: IconButton(
            icon: Icon(Icons.close, size: 24.w),
            onPressed: _showCancelDialog,
          ),
          actions: [
            if (_hasError)
              IconButton(
                icon: Icon(Icons.refresh, size: 24.w),
                onPressed: _reloadWebView,
                tooltip: 'Reload',
              ),
          ],
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading || _isProcessingPayment)
              Container(
                color: Colors.white,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(),
                      SizedBox(height: 16.h),
                      Text(
                        _isProcessingPayment || _paymentCompleted
                            ? 'Processing payment...'
                            : 'Loading PayPal...',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32.w),
                        child: Text(
                          _isProcessingPayment || _paymentCompleted
                              ? 'Please wait while we confirm your payment'
                              : 'Please wait while we connect you to PayPal',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 14.sp,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showCancelDialog() {
    if (_paymentCompleted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Cancel Payment?',
          style: TextStyle(fontSize: 18.sp),
        ),
        content: Text(
          'Are you sure you want to cancel this payment?',
          style: TextStyle(fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'No, Continue',
              style: TextStyle(fontSize: 14.sp),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _completePayment(false, errorMessage: 'Payment cancelled by user');
            },
            child: Text(
              'Yes, Cancel',
              style: TextStyle(fontSize: 14.sp),
            ),
          ),
        ],
      ),
    );
  }
}