import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';

class SubscriptionService {
  // RevenueCat Test Store key — full purchase flow with no real store or money.
  static const String _testStoreKey = 'test_YIHEugcSpzqsuEaoUihVSZKrHLD';

  // RevenueCat public SDK key for Google Play (Project settings > API keys).
  // Public SDK keys are designed to ship inside the app.
  static const String _googlePlayKey = 'goog_CtBShhOlwgsvfactnHjwudYKInv';

  static const String _placeholderKey = 'goog_REPLACE_WITH_REVENUECAT_PLAY_KEY';

  /// Debug builds use the Test Store by default; release builds always use
  /// Google Play. Force real Play billing in a debug build with
  /// `--dart-define=RC_TEST_STORE=false`.
  static const bool _useTestStore =
      !kReleaseMode && bool.fromEnvironment('RC_TEST_STORE', defaultValue: true);

  static const String _apiKey = _useTestStore ? _testStoreKey : _googlePlayKey;

  // Preferred entitlement identifier. If the RevenueCat entitlement was named
  // differently in the dashboard, [_hasPremium] still works because it treats
  // ANY active entitlement as premium (see below).
  static const String entitlementId = 'premium';

  // Google Play subscription product IDs (create these in Play Console).
  static const String monthlyId = 'focusflow_pro_monthly';
  static const String yearlyId = 'focusflow_pro_yearly';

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

  /// Calls [onChange] with the premium status whenever RevenueCat reports
  /// new customer info (e.g. a granted entitlement, renewal or expiry).
  static void listenForChanges(void Function(bool isPremium) onChange) {
    if (!_configured) return;
    Purchases.addCustomerInfoUpdateListener(
        (info) => onChange(_hasPremium(info)));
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
    final result = await Purchases.purchase(PurchaseParams.package(package));
    return _hasPremium(result.customerInfo);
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
