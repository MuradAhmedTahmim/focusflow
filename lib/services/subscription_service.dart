import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';

class SubscriptionService {
  // TODO(phase6): Replace with the real RevenueCat public SDK key before
  // shipping. Until then, init() short-circuits and purchases won't work.
  // Get it from RevenueCat dashboard → Project → API keys (public app key).
  static const String _apiKey = 'YOUR_REVENUECAT_API_KEY';

  static const String _placeholderKey = 'YOUR_REVENUECAT_API_KEY';
  static const String entitlementId = 'premium';

  static const String weeklyId = 'focusflow_weekly';
  static const String monthlyId = 'focusflow_monthly';

  /// True once [init] has successfully configured the SDK. When the API key
  /// is still the placeholder, this stays false and all calls no-op safely.
  static bool get isConfigured => _configured;
  static bool _configured = false;

  static Future<void> init() async {
    if (_apiKey == _placeholderKey) {
      debugPrint(
          'SubscriptionService: placeholder API key — purchases disabled. '
          'Set a real RevenueCat key in subscription_service.dart.');
      return;
    }
    await Purchases.setLogLevel(LogLevel.debug);
    await Purchases.configure(PurchasesConfiguration(_apiKey));
    _configured = true;
  }

  static Future<void> login(String userId) async {
    if (!_configured) return;
    await Purchases.logIn(userId);
  }

  static Future<void> logout() async {
    if (!_configured) return;
    await Purchases.logOut();
  }

  static Future<bool> isPremium() async {
    if (!_configured) return false;
    final customerInfo = await Purchases.getCustomerInfo();
    return customerInfo.entitlements.active.containsKey(entitlementId);
  }

  static Future<List<Package>> getPackages() async {
    if (!_configured) return [];
    final offerings = await Purchases.getOfferings();
    return offerings.current?.availablePackages ?? [];
  }

  /// Attempts a purchase. Returns the resulting premium status.
  ///
  /// Throws [PurchasesErrorCode] wrapped in [PlatformException] on real
  /// failures EXCEPT user cancellation, which returns false quietly so the
  /// caller can distinguish "cancelled" from "errored" via [wasCancelled].
  static Future<bool> purchase(Package package) async {
    if (!_configured) {
      throw StateError('Purchases not configured — set the RevenueCat API key.');
    }
    final result = await Purchases.purchasePackage(package);
    return result.entitlements.active.containsKey(entitlementId);
  }

  static Future<bool> restore() async {
    if (!_configured) return false;
    final customerInfo = await Purchases.restorePurchases();
    return customerInfo.entitlements.active.containsKey(entitlementId);
  }

  /// Whether a thrown purchase error was a user cancellation (not a real error).
  static bool wasCancelled(Object error) {
    if (error is! PlatformException) return false;
    return PurchasesErrorHelper.getErrorCode(error) ==
        PurchasesErrorCode.purchaseCancelledError;
  }
}
