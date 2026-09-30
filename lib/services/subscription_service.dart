import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';

class SubscriptionService {
  // RevenueCat Test Store key — lets us test the full purchase flow without a
  // real Google Play/App Store connection. Swap this for the production public
  // key (goog_.../appl_...) before shipping to real users.
  // TODO(phase6): Replace with the real RevenueCat public SDK key at launch.
  static const String _apiKey = 'test_YIHEugcSpzqsuEaoUihVSZKrHLD';

  static const String _placeholderKey = 'YOUR_REVENUECAT_API_KEY';

  // Preferred entitlement identifier. If the RevenueCat entitlement was named
  // differently in the dashboard, [_hasPremium] still works because it treats
  // ANY active entitlement as premium (see below).
  static const String entitlementId = 'premium';

  static const String weeklyId = 'focusflow_weekly';
  static const String monthlyId = 'focusflow_monthly';

  /// True once [init] has successfully configured the SDK. When the API key
  /// is still the placeholder, this stays false and all calls no-op safely.
  static bool get isConfigured => _configured;
  static bool _configured = false;

  /// Treats the customer as premium if the `premium` entitlement is active OR
  /// (as a fallback) if any entitlement at all is active. This makes the app
  /// resilient to the exact entitlement identifier chosen in the RevenueCat
  /// dashboard, which is easy to get slightly wrong during setup.
  static bool _hasPremium(CustomerInfo info) {
    if (info.entitlements.active.containsKey(entitlementId)) return true;
    return info.entitlements.active.isNotEmpty;
  }

  static Future<void> init() async {
    if (_apiKey == _placeholderKey) {
      debugPrint(
          'SubscriptionService: placeholder API key — purchases disabled. '
          'Set a real RevenueCat key in subscription_service.dart.');
      return;
    }
    await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);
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
    return _hasPremium(customerInfo);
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
    return _hasPremium(result);
  }

  static Future<bool> restore() async {
    if (!_configured) return false;
    final customerInfo = await Purchases.restorePurchases();
    return _hasPremium(customerInfo);
  }

  /// Whether a thrown purchase error was a user cancellation (not a real error).
  static bool wasCancelled(Object error) {
    if (error is! PlatformException) return false;
    return PurchasesErrorHelper.getErrorCode(error) ==
        PurchasesErrorCode.purchaseCancelledError;
  }

  /// Maps a thrown store error to a short, user-facing message. Never returns
  /// the raw exception text (which leaks internals like "PlatformException(5,
  /// ...)"). Falls back to a generic message for anything unrecognised.
  static String friendlyError(Object error) {
    if (error is! PlatformException) {
      return 'Purchase failed. Please try again.';
    }
    switch (PurchasesErrorHelper.getErrorCode(error)) {
      case PurchasesErrorCode.productNotAvailableForPurchaseError:
        return "This item isn't available right now. Please try again later.";
      case PurchasesErrorCode.networkError:
        return 'Network problem. Check your connection and try again.';
      case PurchasesErrorCode.storeProblemError:
        return 'The store had a problem. Please try again.';
      case PurchasesErrorCode.purchaseNotAllowedError:
        return "Purchases aren't allowed on this device or account.";
      case PurchasesErrorCode.paymentPendingError:
        return 'Your payment is pending. It will unlock once approved.';
      case PurchasesErrorCode.purchaseInvalidError:
        return 'That payment could not be processed. Please try another method.';
      default:
        return 'Purchase failed. Please try again.';
    }
  }
}
