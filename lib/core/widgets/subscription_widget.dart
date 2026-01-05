import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import '../../features/payment/package_list_screen.dart';
import '../../services/app_state.dart';

class SubscriptionGuard extends StatefulWidget {
  final Widget child;

  const SubscriptionGuard({Key? key, required this.child}) : super(key: key);

  @override
  State<SubscriptionGuard> createState() => _SubscriptionGuardState();
}

class _SubscriptionGuardState extends State<SubscriptionGuard> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _verifySubscription();
  }

  Future<void> _verifySubscription() async {
    try {
      final appState = context.read<AppState>();

      if (appState.packageData == null) {
        await appState.fetchPackages();
      }

      if (appState.packageData?.activePackage == null) {
        await appState.checkSubscriptionStatus();
      }

    } catch (e) {
      debugPrint('Subscription verification error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            strokeWidth: 3.w, // Updated to .w
            valueColor: AlwaysStoppedAnimation<Color>(Colors.red), // Optional: Add brand color
          ),
        ),
      );
    }

    if (!appState.isSubscribed) {
      return const PackageListScreen();
    }

    return widget.child;
  }
}