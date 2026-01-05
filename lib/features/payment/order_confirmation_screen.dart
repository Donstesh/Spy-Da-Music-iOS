import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final bool isSuccess;
  final String orderId;
  final double amount;

  const OrderConfirmationScreen({
    Key? key,
    required this.isSuccess,
    required this.orderId,
    required this.amount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          isSuccess ? 'Order Confirmation' : 'Payment Failed',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSuccess ? Icons.check_circle : Icons.error,
                color: isSuccess ? Colors.green : Colors.red,
                size: 100.w,
              ),
              SizedBox(height: 20.h),
              Text(
                isSuccess ? 'Payment Successful!' : 'Payment Failed',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                'Order #$orderId',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16.sp,
                ),
              ),
              SizedBox(height: 5.h),
              Text(
                'Amount: £${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16.sp,
                ),
              ),
              SizedBox(height: 20.h),
              Text(
                isSuccess
                    ? 'Thank you for your purchase. Your order has been confirmed and will be processed shortly.'
                    : 'There was an issue processing your payment. Please try again or contact support.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16.sp,
                ),
              ),
              SizedBox(height: 30.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSuccess ? Colors.green : Colors.red,
                  padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 15.h),
                ),
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: Text(
                  isSuccess ? 'Back to Home' : 'Try Again',
                  style: TextStyle(fontSize: 16.sp),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}