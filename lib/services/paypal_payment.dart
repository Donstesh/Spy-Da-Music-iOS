
class PayPalService {
  // Configuration
  static const bool sandbox = false;

  // Helper getters for UI configuration
  static String get baseUrl => 'https://www.paypal.com';

  /// Generates the PayPal checkout URL for a given order ID
  static String getCheckoutUrl(String orderId) {
    return '$baseUrl/checkoutnow?token=$orderId';
  }

  /// Validates PayPal return URLs (for WebView navigation handling)
  static bool isSuccessUrl(String url) {
    return url.contains('return') ||
        url.contains('success') ||
        url.contains('/checkoutnow/done') ||
        url.contains('payment=completed') ||
        url.contains('capture');
  }

  static bool isCancelUrl(String url) {
    return url.contains('cancel') ||
        url.contains('cancelled') ||
        url.contains('useraction=cancel');
  }

  /// Extracts order ID from PayPal URL (if needed)
  static String? extractOrderIdFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.queryParameters['token'];
    } catch (e) {
      return null;
    }
  }

  /// Helper method to format amount for display
  static String formatAmount(double amount) {
    return '£${amount.toStringAsFixed(2)}';
  }

  /// Validates if the order ID looks like a valid PayPal order ID
  static bool isValidOrderId(String orderId) {
    return orderId.isNotEmpty && orderId.length > 10;
  }
}