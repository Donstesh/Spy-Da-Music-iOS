import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/services/app_state.dart';
import 'package:spyda_music/services/auth_service.dart';
import 'package:spyda_music/features/auth/profile/user_profile_screen.dart';
import 'package:spyda_music/core/models/profile_model.dart';
import 'package:spyda_music/services/connectivity_service.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../features/downloads/downloads_screen.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final String _appVersion = 'v1.0.31';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkConnectivityFirst();
    });
  }

  Future<void> _checkConnectivityFirst() async {
    try {
      final isConnected = await ConnectivityService.isConnected();

      if (!mounted) return;

      if (!isConnected) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DownloadsScreen()),
        );
        return;
      }

      await _initializeAndNavigate();
    } catch (e) {
      if (mounted) {
        // If connectivity check fails, assume offline and go to downloads
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DownloadsScreen()),
        );
      }
    }
  }

  Future<void> _initializeAndNavigate() async {
    final appState = Provider.of<AppState>(context, listen: false);

    try {
      await appState.initializeApp();
      final isAuthenticated = await AuthService.isAuthenticated();

      if (!mounted) return;

      if (isAuthenticated) {
        await _handleAuthenticatedUser(appState);
      } else {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _handleAuthenticatedUser(AppState appState) async {
    try {
      // First ensure subscription data is loaded
      if (appState.packageData == null) {
        await appState.fetchPackages();
      }

      // Then check profile completion
      final profileData = await ApiService().getProfile();

      if (_isProfileIncomplete(profileData)) {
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

        if (isCompleted == true && mounted) {
          _navigateBasedOnSubscription(appState);
        }
      } else {
        _navigateBasedOnSubscription(appState);
      }
    } catch (e) {
      if (mounted) _navigateBasedOnSubscription(appState);
    }
  }

  void _navigateBasedOnSubscription(AppState appState) {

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
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                color: Colors.black, // Black background behind image
                child: Image.asset(
                  'assets/images/splash.jpg',
                  height: 150.h,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.black,
                    child: Icon(Icons.music_note, size: 100.w, color: Colors.red),
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: Colors.grey[800]!.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 1.w,
                  ),
                ),
                child: Text(
                  _appVersion,
                  style: GoogleFonts.roboto(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(height: 30.h),
              CircularProgressIndicator(
                color: Colors.grey[700],
                strokeWidth: 2.w,
              ),
              SizedBox(height: 20.h),
              Text(
                'Loading...',
                style: GoogleFonts.poppins(
                  color: Colors.grey[400],
                  fontSize: 14.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}