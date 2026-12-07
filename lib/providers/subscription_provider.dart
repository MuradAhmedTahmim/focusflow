import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide PurchaseResult;
import '../services/subscription_service.dart';

/// Outcome of a purchase or restore attempt, so the UI can show the right
/// message instead of treating every non-success as "nothing happened".
enum PurchaseResult { success, cancelled, error }

class SubscriptionProvider extends ChangeNotifier {
  bool _isPremium = false;
  bool _isLoading = false;
  List<Package> _packages = [];
  String? _error;

  bool get isPremium => _isPremium;
  bool get isLoading => _isLoading;
  List<Package> get packages => _packages;
  String? get error => _error;

  /// True when the RevenueCat SDK is configured with a real key. When false,
  /// the paywall shows fallback pricing and purchases are unavailable.
  bool get purchasesAvailable => SubscriptionService.isConfigured;

  SubscriptionProvider() {
    _checkStatus();
    SubscriptionService.listenForChanges((premium) {
      if (premium == _isPremium) return;
      _isPremium = premium;
      notifyListeners();
    });
  }

  Future<void> _checkStatus() async {
    try {
      _isPremium = await SubscriptionService.isPremium();
    } catch (e) {
      debugPrint('SubscriptionProvider._checkStatus error: $e');
    }
    notifyListeners();
  }

  Future<void> loadPackages() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _packages = await SubscriptionService.getPackages();
    } catch (e) {
      _error = SubscriptionService.friendlyError(e);
      debugPrint('SubscriptionProvider.loadPackages error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<PurchaseResult> purchase(Package package) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    PurchaseResult result;
    try {
      final success = await SubscriptionService.purchase(package);
      if (success) {
        _isPremium = true;
        result = PurchaseResult.success;
      } else {
        // The store reported success but no entitlement is active. This almost
        // always means the product isn't attached to an entitlement in the
        // RevenueCat dashboard — surface a clean message and log a dev hint.
        _error = "Purchase didn't complete. Please try again.";
        debugPrint('SubscriptionProvider.purchase: purchase succeeded but no '
            'active entitlement was granted. Check that the product is attached '
            'to an entitlement in the RevenueCat dashboard.');
        result = PurchaseResult.error;
      }
    } catch (e) {
      if (SubscriptionService.wasCancelled(e)) {
        result = PurchaseResult.cancelled;
      } else {
        _error = SubscriptionService.friendlyError(e);
        debugPrint('SubscriptionProvider.purchase error: $e');
        result = PurchaseResult.error;
      }
    }

    _isLoading = false;
    notifyListeners();
    return result;
  }

  Future<bool> restore() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    var success = false;
    try {
      success = await SubscriptionService.restore();
      if (success) _isPremium = true;
    } catch (e) {
      _error = SubscriptionService.friendlyError(e);
      debugPrint('SubscriptionProvider.restore error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> loginUser(String userId) async {
    try {
      await SubscriptionService.login(userId);
      await _checkStatus();
    } catch (e) {
      debugPrint('SubscriptionProvider.loginUser error: $e');
    }
  }

  Future<void> logoutUser() async {
    try {
      await SubscriptionService.logout();
    } catch (e) {
      debugPrint('SubscriptionProvider.logoutUser error: $e');
    }
    _isPremium = false;
    notifyListeners();
  }

  void refreshStatus() {
    _checkStatus();
  }
}
