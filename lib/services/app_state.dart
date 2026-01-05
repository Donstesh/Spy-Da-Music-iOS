import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/models/package_model.dart';
import '../core/models/subscription_model.dart';
import '../core/models/user_model.dart' as user_model;
import 'api_service.dart';
import 'auth_service.dart';

class AppState with ChangeNotifier {
  user_model.LoginResponse _authState = user_model.LoginResponse(
    accessToken: '',
    tokenType: 'Bearer',
  );
  SubscriptionResponse? _subscriptionData;
  PackageResponse? _packageData;
  bool _isLoading = false;

  user_model.LoginResponse get authState => _authState;
  bool get isLoading => _isLoading;
  SubscriptionData? get subscriptionData => _subscriptionData?.data;
  PackageResponse? get packageData => _packageData;

  bool get isSubscribed {
    if (_packageData?.activePackage != null) {
      return !_isSubscriptionExpired(_packageData!.activePackage!);
    }
    return false;
  }

  bool _isSubscriptionExpired(ActivePackage package) {
    try {
      final endDate = _parseDate(package.endsAt);
      if (endDate == null) {
        return true;
      }

      final now = DateTime.now();
      final isExpired = endDate.isBefore(now);
      return isExpired;
    } catch (e) {
      return true;
    }
  }

  Future<void> initializeApp() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await AuthService.getValidToken();
      final userData = await AuthService.getUserData();

      if (token != null && userData != null) {
        _authState = user_model.LoginResponse(
          user: user_model.User.fromJson(userData),
          accessToken: token,
          tokenType: 'Bearer',
        );
        await fetchPackages();
        if (_packageData?.activePackage == null) {
          await checkSubscriptionStatus();
        }
      }
    } catch (e) {
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  DateTime? _parseDate(String dateString) {
    final formats = [
      DateFormat('dd/MM/yyyy'),
      DateFormat('yyyy-MM-dd'),
      DateFormat('yyyy-MM-dd HH:mm:ss'),
      DateFormat('yyyy-MM-ddTHH:mm:ssZ'),
    ];

    for (var format in formats) {
      try {
        return format.parse(dateString);
      } catch (_) {}
    }
    return null;
  }

  Future<void> checkSubscriptionStatus() async {
    if (_isLoading) return;

    _isLoading = true;
    try {
      final response = await ApiService().getSubscription();
      if (response.code == 200) {
        _subscriptionData = response;
      }
    } catch (e) {
    } finally {
      _isLoading = false;
      Future.microtask(() => notifyListeners());
    }
  }

  Future<void> fetchPackages() async {
    if (_isLoading) return;

    _isLoading = true;
    try {
      final response = await ApiService().fetchPackageList();
      _packageData = response;
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      Future.microtask(() => notifyListeners());
    }
  }

  Future<void> login(user_model.LoginResponse response) async {
    _authState = response;
    notifyListeners();

    try {
      await Future.wait([
        fetchPackages(),
        checkSubscriptionStatus(),
      ]);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  void logout() {
    _authState = user_model.LoginResponse(
      accessToken: '',
      tokenType: 'Bearer',
    );
    _subscriptionData = null;
    _packageData = null;
    notifyListeners();
  }

  void updateAuthState(user_model.LoginResponse newState) {
    _authState = newState;
    notifyListeners();
  }
}