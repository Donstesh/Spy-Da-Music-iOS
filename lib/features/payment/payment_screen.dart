import 'package:flutter/material.dart';
import 'package:spyda_music/core/models/package_model.dart';
import 'package:spyda_music/services/payment_service.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PaymentScreen extends StatefulWidget {
  final Package package;

  const PaymentScreen({Key? key, required this.package}) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _discountCodeController = TextEditingController();
  String _selectedPaymentMethod = 'paypal'; // Default to PayPal
  bool _isProcessing = false;
  bool _discountApplied = false;

  @override
  void dispose() {
    _discountCodeController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    setState(() => _isProcessing = true);

    try {
      debugPrint('=== PROCESSING PAYMENT ===');
      debugPrint('Package: ${widget.package.title}');
      debugPrint('Payment method: $_selectedPaymentMethod');
      debugPrint('Discount code: ${_discountCodeController.text}');

      if (_selectedPaymentMethod == 'paypal') {
        await PaymentService.payWithPayPal(
          context: context,
          package: widget.package,
          discountCode: _discountCodeController.text.isNotEmpty
              ? _discountCodeController.text
              : null,
        );
      } else if (_selectedPaymentMethod == 'card') {
        debugPrint('Processing card payment...');
        // Show card payment unavailable message
        _showCardUnavailableDialog(context);
      }
    } catch (e) {
      debugPrint('=== PAYMENT ERROR ===');
      debugPrint('Error: $e');

      // Clean up the error message to remove "Exception:" prefix
      String errorMessage = e.toString();
      if (errorMessage.contains('Exception:')) {
        errorMessage = errorMessage.replaceAll('Exception:', '').trim();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment Failed: $errorMessage'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showCardUnavailableDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: BorderSide(color: Colors.orange.shade400, width: 2.w),
        ),
        title: Text(
          'Card Payment Unavailable',
          style: TextStyle(
            color: Colors.orange.shade400,
            fontWeight: FontWeight.bold,
            fontSize: 18.sp,
          ),
        ),
        content: Text(
          'Credit/Debit card payments are currently being set up. Please use PayPal for now.',
          style: TextStyle(color: Colors.white, fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'OK',
              style: TextStyle(color: Colors.white, fontSize: 14.sp),
            ),
          ),
        ],
      ),
    );
  }

  void _validateDiscountCode() async {
    if (_discountCodeController.text.isEmpty) {
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // You might want to add a discount validation API call here
      await Future.delayed(const Duration(seconds: 1)); // Simulate API call

      setState(() {
        _discountApplied = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Discount code applied successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid discount code: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        'Payment',
        style: TextStyle(color: Colors.white, fontSize: 18.sp),
      ),
      backgroundColor: Colors.black,
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildOrderSummary(),
          SizedBox(height: 24.h),
          _buildDiscountCodeField(),
          SizedBox(height: 24.h),
          _buildPaymentMethods(),
          SizedBox(height: 32.h),
          _buildPayNowButton(),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Order Summary',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16.h),
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            children: [
              _buildSummaryRow('Package:', widget.package.title),
              SizedBox(height: 8.h),
              _buildSummaryRow(
                'Billing Cycle:',
                '${widget.package.timePeriod} ${widget.package.timePeriodType}',
              ),
              SizedBox(height: 8.h),
              _buildSummaryRow(
                'Amount:',
                '£${widget.package.amount.toStringAsFixed(2)}',
                isAmount: true,
              ),
              if (_discountApplied) ...[
                SizedBox(height: 8.h),
                _buildSummaryRow(
                  'Discount Applied:',
                  'Yes',
                  isDiscount: true,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isAmount = false, bool isDiscount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDiscount ? Colors.green : Colors.white70,
            fontWeight: isDiscount ? FontWeight.bold : FontWeight.normal,
            fontSize: 14.sp,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: isAmount ? Colors.white : (isDiscount ? Colors.green : Colors.white),
            fontWeight: isAmount || isDiscount ? FontWeight.bold : FontWeight.normal,
            fontSize: 14.sp,
          ),
        ),
      ],
    );
  }

  Widget _buildDiscountCodeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Discount Code',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8.h),
        TextField(
          controller: _discountCodeController,
          style: TextStyle(color: Colors.white, fontSize: 14.sp),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[900],
            hintText: 'Enter discount code',
            hintStyle: TextStyle(color: Colors.white54, fontSize: 14.sp),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide.none,
            ),
            suffixIcon: _discountApplied
                ? IconButton(
              icon: Icon(Icons.check_circle, color: Colors.green, size: 24.w),
              onPressed: () {
                setState(() {
                  _discountCodeController.clear();
                  _discountApplied = false;
                });
              },
            )
                : IconButton(
              icon: _isProcessing
                  ? SizedBox(
                width: 20.w,
                height: 20.h,
                child: CircularProgressIndicator(strokeWidth: 2.w),
              )
                  : Icon(Icons.check, color: Colors.grey, size: 24.w),
              onPressed: _isProcessing ? null : _validateDiscountCode,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethods() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Method',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            children: [
              _buildPaymentMethodTile(
                value: 'card',
                title: 'Credit/Debit Card',
                subtitle: 'Pay with Visa, Mastercard, etc.',
                icon: Icon(Icons.credit_card, color: Colors.white, size: 24.w),
                enabled: false, // Disable card payments for now
              ),
              _buildPaymentMethodTile(
                value: 'paypal',
                title: 'PayPal',
                subtitle: 'Pay with your PayPal account',
                icon: Image.asset(
                  'assets/icon/paypal.png',
                  width: 24.w,
                  height: 24.h,
                ),
                enabled: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  RadioListTile<String> _buildPaymentMethodTile({
    required String value,
    required String title,
    required String subtitle,
    required Widget icon,
    required bool enabled,
  }) {
    return RadioListTile<String>(
      title: Text(
        title,
        style: TextStyle(
          color: enabled ? Colors.white : Colors.white54,
          fontSize: 16.sp,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: enabled ? Colors.white70 : Colors.white30,
          fontSize: 14.sp,
        ),
      ),
      value: value,
      groupValue: _selectedPaymentMethod,
      onChanged: enabled
          ? (value) {
        setState(() {
          _selectedPaymentMethod = value!;
        });
      }
          : null,
      activeColor: Colors.green,
      secondary: icon,
    );
  }

  Widget _buildPayNowButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isProcessing ? null : _processPayment,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          padding: EdgeInsets.symmetric(vertical: 16.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: _isProcessing
            ? SizedBox(
          width: 20.w,
          height: 20.h,
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            strokeWidth: 2.w,
          ),
        )
            : Text(
          _selectedPaymentMethod == 'paypal'
              ? 'PAY WITH PAYPAL'
              : 'PAY WITH CARD',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}