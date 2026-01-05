// user_provider.dart
import 'package:flutter/material.dart';
import '../core/models/user_model.dart';

class UserProvider with ChangeNotifier {
  LoginResponse? _userData;

  LoginResponse? get userData => _userData;
  User get user => _userData?.effectiveUser ?? User.empty;

  void setUserData(LoginResponse userData) {
    _userData = userData;
    notifyListeners();
  }

  void clearUser() {
    _userData = null;
    notifyListeners();
  }
}