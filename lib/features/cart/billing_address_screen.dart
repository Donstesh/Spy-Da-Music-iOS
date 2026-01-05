import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/models/billing_address_model.dart';
import '../../core/models/cart_model.dart';
import '../../core/models/user_model.dart';
import '../../services/user_provider.dart';
import '../payment/payment_processing_screen.dart';

class BillingAddressScreen extends StatefulWidget {
  final String paymentMethod;
  final Cart cart;
  final double totalAmount;

  const BillingAddressScreen({
    Key? key,
    required this.paymentMethod,
    required this.cart,
    required this.totalAmount,
  }) : super(key: key);

  @override
  _BillingAddressScreenState createState() => _BillingAddressScreenState();
}

class _BillingAddressScreenState extends State<BillingAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late BillingAddress _billingAddress;
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _countryController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = Provider.of<UserProvider>(context, listen: false).user;
    _firstNameController.text = user.firstName;
    _lastNameController.text = user.lastName;
    _emailController.text = user.email;
    // Initialize with empty values for other fields
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'Billing Address',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildNameFields(),
              SizedBox(height: 16.h),
              _buildTextField(
                controller: _streetController,
                label: 'Street Address',
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              SizedBox(height: 16.h),
              _buildCityStateFields(),
              SizedBox(height: 16.h),
              _buildTextField(
                controller: _postalCodeController,
                label: 'Postal Code',
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              SizedBox(height: 16.h),
              _buildTextField(
                controller: _countryController,
                label: 'Country',
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              SizedBox(height: 16.h),
              _buildTextField(
                controller: _emailController,
                label: 'Email',
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Required';
                  if (!value!.contains('@')) return 'Invalid email';
                  return null;
                },
                keyboardType: TextInputType.emailAddress,
              ),
              SizedBox(height: 16.h),
              _buildTextField(
                controller: _phoneController,
                label: 'Phone Number',
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                keyboardType: TextInputType.phone,
              ),
              SizedBox(height: 32.h),
              _buildContinueButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNameFields() {
    return Row(
      children: [
        Expanded(
          child: _buildTextField(
            controller: _firstNameController,
            label: 'First Name',
            validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
          ),
        ),
        SizedBox(width: 16.w),
        Expanded(
          child: _buildTextField(
            controller: _lastNameController,
            label: 'Last Name',
            validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
          ),
        ),
      ],
    );
  }

  Widget _buildCityStateFields() {
    return Row(
      children: [
        Expanded(
          child: _buildTextField(
            controller: _cityController,
            label: 'City',
            validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
          ),
        ),
        SizedBox(width: 16.w),
        Expanded(
          child: _buildTextField(
            controller: _stateController,
            label: 'State/Province',
            validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      style: TextStyle(color: Colors.white, fontSize: 14.sp),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white70, fontSize: 14.sp),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey.shade700),
          borderRadius: BorderRadius.circular(8.r),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.blue),
          borderRadius: BorderRadius.circular(8.r),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.red),
          borderRadius: BorderRadius.circular(8.r),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.red),
          borderRadius: BorderRadius.circular(8.r),
        ),
        filled: true,
        fillColor: Colors.grey[900],
      ),
      keyboardType: keyboardType,
      validator: validator,
    );
  }

  Widget _buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          backgroundColor: Colors.blue[800],
        ),
        onPressed: _submitForm,
        child: Text(
          'CONTINUE TO PAYMENT',
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _submitForm() {
    if (_formKey.currentState?.validate() ?? false) {
      final billingAddress = BillingAddress(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        street: _streetController.text,
        city: _cityController.text,
        state: _stateController.text,
        postalCode: _postalCodeController.text,
        country: _countryController.text,
        email: _emailController.text,
        phone: _phoneController.text,
      );

      // Navigate to payment screen based on selected method
      if (widget.paymentMethod == 'card') {
        _handleStripePayment(billingAddress);
      } else if (widget.paymentMethod == 'paypal') {
        _handlePayPalPayment(billingAddress);
      }
    }
  }

  void _handleStripePayment(BillingAddress billingAddress) {
    // You'll need to modify your existing _handleStripePayment function
    // to accept the billing address parameter
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentProcessingScreen(
          paymentMethod: 'stripe',
          cart: widget.cart,
          totalAmount: widget.totalAmount,
          billingAddress: billingAddress,
        ),
      ),
    );
  }

  void _handlePayPalPayment(BillingAddress billingAddress) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentProcessingScreen(
          paymentMethod: 'paypal',
          cart: widget.cart,
          totalAmount: widget.totalAmount,
          billingAddress: billingAddress,
        ),
      ),
    );
  }
}