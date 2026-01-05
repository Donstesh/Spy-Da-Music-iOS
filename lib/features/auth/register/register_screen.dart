import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/models/auth_settings_model.dart';
import '../../../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  bool _isLoading = false;
  bool _isCheckingRegistration = true; // Start with checking
  AuthSettings? _authSettings;
  bool _showRegistrationForm = false; // Control whether to show form or loading

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _userNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _listenerType = 'Normal';

  final List<String> _listenerTypes = [
    'Normal',
    'DJ',
    'Retail',
    'Broadcast'
  ];

  @override
  void initState() {
    super.initState();
    _checkRegistrationAvailability();
  }

  Future<void> _checkRegistrationAvailability() async {
    try {
      final settings = await _apiService.getAuthSettings();
      setState(() => _authSettings = settings);

      // If registration is enabled, show the form
      if (settings.registrationEnabled) {
        setState(() {
          _showRegistrationForm = true;
          _isCheckingRegistration = false;
        });
      } else {
        // If registration is disabled, show the dialog and don't show form
        setState(() => _isCheckingRegistration = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showRegistrationDisabledDialog(settings.registrationMessage);
        });
      }
    } catch (e) {
      // If we can't fetch settings, assume registration is enabled
      debugPrint('Failed to fetch registration settings: $e');
      setState(() {
        _authSettings = AuthSettings(
          registrationEnabled: true,
          registrationMessage: '',
        );
        _showRegistrationForm = true;
        _isCheckingRegistration = false;
      });
    }
  }

  void _showRegistrationDisabledDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async => false, // Prevent back button from dismissing
          child: Dialog(
            backgroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
              side: const BorderSide(color: Colors.red, width: 2),
            ),
            child: Container(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Warning Icon
                  Container(
                    width: 80.w,
                    height: 80.w,
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.red, width: 2.w),
                    ),
                    child: Icon(
                      Icons.warning_rounded,
                      color: Colors.red,
                      size: 40.w,
                    ),
                  ),
                  SizedBox(height: 24.h),

                  // Title
                  Text(
                    'Registration Unavailable',
                    style: GoogleFonts.roboto(
                      fontSize: 20.sp,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16.h),

                  // Message from API
                  Text(
                    message.isNotEmpty
                        ? message
                        : 'Registration is currently disabled. Please try again later.',
                    style: GoogleFonts.roboto(
                      fontSize: 14.sp,
                      color: Colors.white70,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 24.h),

                  // OK Button - This should navigate back to previous screen
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // Close dialog and navigate back
                        Navigator.of(context).pop();
                        Navigator.of(context).pop(); // Go back to previous screen
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      child: Text(
                        'OK',
                        style: GoogleFonts.roboto(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await _apiService.register(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        userName: _userNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        listenerType: _listenerType,
      );

      // This will only execute if registration is successful
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Registration successful! Please check your email to verify.',
            style: GoogleFonts.roboto(fontSize: 14.sp),
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );

      Navigator.pop(context);

    } catch (e) {
      String errorMessage = e.toString();

      // Show errors as snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorMessage,
            style: GoogleFonts.roboto(fontSize: 14.sp),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _userNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _isCheckingRegistration
            ? _buildLoadingScreen()
            : _showRegistrationForm
            ? _buildRegistrationForm()
            : _buildRegistrationDisabledScreen(),
      ),
    );
  }

  Widget _buildRegistrationForm() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20.w),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 40.h),
            Text(
              'Create Account',
              style: GoogleFonts.roboto(
                fontSize: 30.sp,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              'Join us today',
              style: GoogleFonts.roboto(
                fontSize: 16.sp,
                color: Colors.white70,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 40.h),

            // First Name Field
            TextFormField(
              controller: _firstNameController,
              validator: (value) => value?.isEmpty ?? true ? 'First name is required' : null,
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
              decoration: _inputDecoration('First Name', Icons.person),
            ),
            SizedBox(height: 20.h),

            // Last Name Field
            TextFormField(
              controller: _lastNameController,
              validator: (value) => value?.isEmpty ?? true ? 'Last name is required' : null,
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
              decoration: _inputDecoration('Last Name', Icons.person),
            ),
            SizedBox(height: 20.h),

            // Username Field
            TextFormField(
              controller: _userNameController,
              validator: (value) => value?.isEmpty ?? true ? 'Username is required' : null,
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
              decoration: _inputDecoration('Username', Icons.person_outline),
            ),
            SizedBox(height: 20.h),

            // Email Field
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.isEmpty) return 'Email is required';
                if (!value.contains('@')) return 'Enter a valid email';
                return null;
              },
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
              decoration: _inputDecoration('Email', Icons.email),
            ),
            SizedBox(height: 20.h),

            // Password Field
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              validator: (value) {
                if (value == null || value.isEmpty) return 'Password is required';
                if (value.length < 6) return 'Password must be at least 6 characters';
                return null;
              },
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
              decoration: _inputDecoration('Password', Icons.lock),
            ),
            SizedBox(height: 20.h),

            // Confirm Password Field
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: true,
              validator: (value) {
                if (value == null || value.isEmpty) return 'Please confirm your password';
                if (value != _passwordController.text) return 'Passwords do not match';
                return null;
              },
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
              decoration: _inputDecoration('Confirm Password', Icons.lock),
            ),
            SizedBox(height: 20.h),

            // Listener Type Dropdown
            DropdownButtonFormField<String>(
              value: _listenerType,
              dropdownColor: Colors.black,
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
              decoration: _inputDecoration('Register As', Icons.group),
              items: _listenerTypes.map((type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: Text(
                    type,
                    style: TextStyle(fontSize: 16.sp),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _listenerType = value);
                }
              },
            ),
            SizedBox(height: 24.h),

            // Register Button
            ElevatedButton(
              onPressed: _isLoading ? null : _register,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: EdgeInsets.symmetric(vertical: 16.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: _isLoading
                  ? SizedBox(
                width: 24.w,
                height: 24.w,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.w,
                ),
              )
                  : Text(
                'Register',
                style: GoogleFonts.roboto(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: 16.h),

            // Login Text Button
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Already have an account? Login',
                style: GoogleFonts.roboto(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegistrationDisabledScreen() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100.w,
              height: 100.w,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red, width: 2.w),
              ),
              child: Icon(
                Icons.lock_rounded,
                color: Colors.red,
                size: 50.w,
              ),
            ),
            SizedBox(height: 24.h),

            Text(
              'Registration Closed',
              style: GoogleFonts.roboto(
                fontSize: 24.sp,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: 16.h),

            Text(
              _authSettings?.registrationMessage ??
                  'Registration is currently disabled. Please try again later.',
              style: GoogleFonts.roboto(
                fontSize: 16.sp,
                color: Colors.white70,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: 32.h),

            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: Text(
                'Go Back',
                style: GoogleFonts.roboto(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: 100.h),
          CircularProgressIndicator(
            color: Colors.red,
            strokeWidth: 3.w,
          ),
          SizedBox(height: 20.h),
          Text(
            'Checking registration availability...',
            style: GoogleFonts.roboto(
              color: Colors.white70,
              fontSize: 16.sp,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white70, fontSize: 16.sp),
      prefixIcon: Icon(icon, color: Colors.white70, size: 20.w),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.white70),
        borderRadius: BorderRadius.circular(10.r),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.red),
        borderRadius: BorderRadius.circular(10.r),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.red),
        borderRadius: BorderRadius.circular(10.r),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.red),
        borderRadius: BorderRadius.circular(10.r),
      ),
      errorStyle: TextStyle(fontSize: 12.sp),
    );
  }
}