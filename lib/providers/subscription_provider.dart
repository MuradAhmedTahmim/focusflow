import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../services/subscription_service.dart';

class SubscriptionProvider extends ChangeNotifier {
  bool _isPremium = false;
  bool _isLoading = false;
  List<Package> _packages = [];

  bool get isPremium => _isPremium;
  bool get isLoading => _isLoading;
  List<Package> get packages => _packages;

  SubscriptionProvider() {
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    _isPremium = await SubscriptionService.isPremium();
    notifyListeners();
  }

  Future<void> loadPackages() async {
    _isLoading = true;
    notifyListeners();

    _packages = await SubscriptionService.getPackages();

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> purchase(Package package) async {
    _isLoading = true;
    notifyListeners();

    final success = await SubscriptionService.purchase(package);
    if (success) {
      _isPremium = true;
    }

    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<bool> restore() async {
    _isLoading = true;
    notifyListeners();

    final success = await SubscriptionService.restore();
    if (success) {
      _isPremium = true;
    }

    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> loginUser(String userId) async {
    await SubscriptionService.login(userId);
    await _checkStatus();
  }

  Future<void> logoutUser() async {
    await SubscriptionService.logout();
    _isPremium = false;
    notifyListeners();
  }

  void refreshStatus() {
    _checkStatus();
  }
}
