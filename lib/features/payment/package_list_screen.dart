import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:spyda_music/features/payment/subscribe_screen.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/core/models/package_model.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/services/app_state.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PackageListScreen extends StatefulWidget {
  const PackageListScreen({Key? key}) : super(key: key);

  @override
  State<PackageListScreen> createState() => _PackageListScreenState();
}

class _PackageListScreenState extends State<PackageListScreen> {
  late Future<PackageResponse> _packageFuture;
  final ApiService _apiService = ApiService();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _packageFuture = _fetchPackages();
  }

  Future<PackageResponse> _fetchPackages() async {
    return await _apiService.fetchPackageList();
  }

  Future<void> _refreshData() async {
    setState(() {
      _packageFuture = _fetchPackages();
    });
  }

  bool _isSubscriptionExpired(ActivePackage? subscription) {
    if (subscription == null) return true;
    try {
      final endDate = _dateFormat.parse(subscription.endsAt);
      return endDate.isBefore(DateTime.now());
    } catch (e) {
      return true;
    }
  }

  bool _isCurrentPackage(Package package, {ActivePackage? activePackage}) {
    if (activePackage == null) return false;

    // Compare based on package identifiers - adjust based on your model
    return package.id == activePackage.packageId ||
        package.title == activePackage.title ||
        package.amount == activePackage.subscriptionAmount;
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: BorderSide(color: Colors.red, width: 1.w),
        ),
        title: Text(
          'Confirm Logout',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Colors.white70, fontSize: 16.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white, fontSize: 14.sp),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Logout',
              style: TextStyle(color: Colors.red, fontSize: 14.sp),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final appState = Provider.of<AppState>(context, listen: false);
      await _apiService.logout();
      appState.logout();
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
            (route) => false,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red[900],
          content: Text(
            'Logout failed: ${e.toString()}',
            style: TextStyle(color: Colors.white, fontSize: 14.sp),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          'Subscription Packages',
          style: TextStyle(color: Colors.white, fontSize: 18.sp),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          FutureBuilder<PackageResponse>(
            future: _packageFuture,
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final isExpired = snapshot.data!.activePackage != null
                    ? _isSubscriptionExpired(snapshot.data!.activePackage)
                    : true;

                if (isExpired) {
                  return IconButton(
                    icon: Icon(Icons.logout, size: 24.w),
                    onPressed: () => _handleLogout(context),
                    tooltip: 'Logout',
                  );
                }
              }
              return const SizedBox();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: Colors.white,
        backgroundColor: Colors.black,
        child: FutureBuilder<PackageResponse>(
          future: _packageFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, color: Colors.red, size: 48.w),
                    SizedBox(height: 16.h),
                    Text(
                      'Failed to load packages',
                      style: TextStyle(color: Colors.white, fontSize: 16.sp),
                    ),
                    SizedBox(height: 16.h),
                    ElevatedButton(
                      onPressed: _refreshData,
                      child: Text('Retry', style: TextStyle(fontSize: 14.sp)),
                    ),
                  ],
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.packages.isEmpty) {
              return Center(
                child: Text(
                  'No packages found',
                  style: TextStyle(color: Colors.white, fontSize: 16.sp),
                ),
              );
            }

            final packageData = snapshot.data!;
            final hasActiveSubscription = packageData.activePackage != null;
            final isExpired = hasActiveSubscription
                ? _isSubscriptionExpired(packageData.activePackage)
                : true;

            return Column(
              children: [
                if (packageData.headerImage.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: packageData.headerImage,
                    width: double.infinity,
                    height: 120.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 120.h,
                      color: Colors.grey[800],
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 120.h,
                      color: Colors.grey[800],
                    ),
                  ),
                if (hasActiveSubscription)
                  Padding(
                    padding: EdgeInsets.all(16.w),
                    child: _buildCurrentSubscription(
                      packageData.activePackage!,
                      isExpired: isExpired,
                    ),
                  ),
                if (isExpired)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: Colors.red[900]!.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: Colors.red),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: Colors.red, size: 20.w),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              'Your subscription has expired. Please renew to continue access.',
                              style: TextStyle(color: Colors.white, fontSize: 14.sp),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                SizedBox(height: 8.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Available Packages',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _buildPackageList(
                    packageData.packages['Normal'] ?? [],
                    hasActiveSubscription: hasActiveSubscription && !isExpired,
                    activePackage: packageData.activePackage,
                    isExpired: isExpired,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCurrentSubscription(ActivePackage activePackage, {required bool isExpired}) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isExpired ? Colors.red[900]!.withOpacity(0.2) : Colors.grey[900],
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isExpired ? Colors.red : Colors.transparent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Your Current Subscription',
                style: TextStyle(
                  color: isExpired ? Colors.red[300] : Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (isExpired) ...[
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    'EXPIRED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            activePackage.title,
            style: TextStyle(
              color: isExpired ? Colors.red[300] : Colors.white,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            '${activePackage.timePeriodType}ly - £${activePackage.subscriptionAmount.toStringAsFixed(2)}',
            style: TextStyle(
              color: isExpired ? Colors.red[300] : Colors.white,
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Valid until: ${activePackage.endsAt}',
            style: TextStyle(
              color: isExpired ? Colors.red[300] : Colors.white70,
              fontSize: 14.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageList(
      List<Package> packages,
      {
        bool hasActiveSubscription = false,
        ActivePackage? activePackage,
        required bool isExpired,
      }
      ) {
    return ListView.builder(
      padding: EdgeInsets.all(12.w),
      itemCount: packages.length,
      itemBuilder: (context, index) {
        final package = packages[index];
        final isCurrentPackage = _isCurrentPackage(package, activePackage: activePackage);

        return _buildPackageCard(
          package,
          context,
          hasActiveSubscription: hasActiveSubscription,
          isCurrentPackage: isCurrentPackage,
          isExpired: isExpired,
        );
      },
    );
  }

  Widget _buildPackageCard(
      Package package,
      BuildContext context,
      {
        bool hasActiveSubscription = false,
        bool isCurrentPackage = false,
        required bool isExpired,
      }
      ) {
    // Button is enabled only when subscription is expired OR no active subscription
    final bool isButtonEnabled = isExpired || !hasActiveSubscription;

    return Card(
      margin: EdgeInsets.only(bottom: 12.h),
      color: Colors.grey[900],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
        side: isCurrentPackage
            ? BorderSide(color: Colors.green, width: 2.w)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: isButtonEnabled ? () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SubscribeScreen(package: package),
            ),
          );
        } : null,
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    package.title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '£${package.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                '${package.timePeriod} ${package.timePeriodType}',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16.sp,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                package.description.replaceAll(RegExp(r'<[^>]*>'), ''),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 12.h),
              if (isCurrentPackage)
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      'Active Subscription',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                ),
              if (!isCurrentPackage)
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: isButtonEnabled ? Colors.green : Colors.green.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      'Subscribe Now',
                      style: TextStyle(
                        color: isButtonEnabled ? Colors.white : Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}