import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/services/app_state.dart';
import 'package:spyda_music/features/auth/profile/user_profile_screen.dart';
import 'package:spyda_music/core/models/profile_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _apiService = ApiService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await _apiService.login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      final appState = Provider.of<AppState>(context, listen: false);
      await appState.login(response); // This loads subscription data

      await _checkProfileCompletion();
    } catch (e) {
      String errorMessage = 'An error occurred during login';
      if (e.toString().contains('BadPaddingException')) {
        errorMessage = 'Session expired. Please login again.';
        await FlutterSecureStorage().deleteAll();
      } else {
        errorMessage = e is Exception
            ? e.toString().replaceFirst('Exception: ', '')
            : errorMessage;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              errorMessage,
              style: GoogleFonts.roboto(fontSize: 14.sp),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _checkProfileCompletion() async {
    try {
      final profileData = await _apiService.getProfile();

      if (_isProfileIncomplete(profileData)) {
        // Navigate to profile screen for completion
        final isCompleted = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => UserProfileScreen(
              profileData: profileData,
              forceEditMode: true,
              mustComplete: true,
            ),
          ),
        );

        // Only proceed to dashboard if profile was completed
        if (isCompleted == true && mounted) {
          _navigateBasedOnSubscription();
        }
      } else {
        // Profile is already complete
        _navigateBasedOnSubscription();
      }
    } catch (e) {
      debugPrint('Profile check error: $e');
      if (mounted) {
        _navigateBasedOnSubscription();
      }
    }
  }

  void _navigateBasedOnSubscription() {
    final appState = Provider.of<AppState>(context, listen: false);

    debugPrint('''
  Navigation Decision:
  - Has Package: ${appState.packageData != null}
  - Active Package: ${appState.packageData?.activePackage?.title}
  - Is Subscribed: ${appState.isSubscribed}
  ''');

    if (appState.isSubscribed) {
      Navigator.pushReplacementNamed(context, '/dashboard');
    } else {
      Navigator.pushReplacementNamed(context, '/packages');
    }
  }

  bool _isProfileIncomplete(ProfileResponse profileData) {
    final user = profileData.data.user;
    final detail = user.detail;

    return user.firstName.isEmpty ||
        user.lastName.isEmpty ||
        detail.contactNo.isEmpty ||
        detail.address.isEmpty ||
        detail.city.isEmpty ||
        detail.state.isEmpty ||
        detail.zipcode.isEmpty ||
        detail.country.isEmpty ||
        detail.gender.isEmpty;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 40.h),
                  Text(
                    'Welcome Back',
                    style: GoogleFonts.roboto(
                      fontSize: 30.sp,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Login to continue',
                    style: GoogleFonts.roboto(
                      fontSize: 16.sp,
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 40.h),

                  // Email Field
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Please enter your email';
                      if (!value.contains('@')) return 'Please enter a valid email';
                      return null;
                    },
                    style: TextStyle(color: Colors.white, fontSize: 16.sp),
                    decoration: _inputDecoration('Email', Icons.email),
                  ),
                  SizedBox(height: 20.h),

                  // Password Field
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Please enter your password';
                      if (value.length < 6) return 'Password must be at least 6 characters';
                      return null;
                    },
                    style: TextStyle(color: Colors.white, fontSize: 16.sp),
                    decoration: _inputDecoration('Password', Icons.lock).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility : Icons.visibility_off,
                          color: Colors.white70,
                          size: 20.w,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: 8.h),

                  // Forgot Password
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pushNamed(context, '/forgot-password'),
                      child: Text(
                        'Forgot Password?',
                        style: GoogleFonts.roboto(
                          color: Colors.red,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 24.h),

                  // Login Button
                  ElevatedButton(
                    onPressed: _isLoading ? null : _login,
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
                      'Login',
                      style: GoogleFonts.roboto(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),

                  // Register Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Don\'t have an account? ',
                        style: GoogleFonts.roboto(
                          color: Colors.white70,
                          fontSize: 14.sp,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(context, '/register'),
                        child: Text(
                          'Register',
                          style: GoogleFonts.roboto(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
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