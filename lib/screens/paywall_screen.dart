import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide PurchaseResult;
import '../config/constants.dart';
import '../providers/subscription_provider.dart';
import '../utils/links.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SubscriptionProvider>().loadPackages();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: SafeArea(
        child: Consumer<SubscriptionProvider>(
          builder: (context, sub, child) {
            return Column(
              children: [
                _buildHeader(context, screenWidth, screenHeight),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.06),
                    children: [
                      SizedBox(height: screenHeight * 0.02),
                      _buildFeaturesList(screenWidth),
                      SizedBox(height: screenHeight * 0.03),
                      if (sub.isLoading)
                        const Center(child: CircularProgressIndicator())
                      else
                        _buildPackages(sub, screenWidth),
                      SizedBox(height: screenHeight * 0.02),
                      _buildRestoreButton(context, sub, screenWidth),
                      SizedBox(height: screenHeight * 0.02),
                      _buildLegalText(screenWidth),
                      SizedBox(height: screenHeight * 0.03),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double screenWidth, double screenHeight) {
    return Container(
      padding: EdgeInsets.all(screenWidth * 0.06),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Container(
            width: screenWidth * 0.2,
            height: screenWidth * 0.2,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.primary.withValues(alpha: 0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.workspace_premium,
              size: screenWidth * 0.1,
              color: Colors.white,
            ),
          ),
          SizedBox(height: screenHeight * 0.02),
          Text(
            'Unlock FocusFlow Pro',
            style: TextStyle(
              fontSize: screenWidth * 0.06,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: screenHeight * 0.01),
          Text(
            'Supercharge your productivity',
            style: TextStyle(
              fontSize: screenWidth * 0.038,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesList(double screenWidth) {
    final features = [
      // Keep in sync with what is actually gated in the app.
      ('Weekly Charts & Session History', Icons.bar_chart),
      ('Ambient Focus Sounds', Icons.music_note),
      ('Custom Color Themes', Icons.palette),
      ('Unlimited Task Categories', Icons.category),
      ('Cloud Sync Across Devices', Icons.cloud_sync),
    ];

    return Column(
      children: features.map((f) => Padding(
        padding: EdgeInsets.symmetric(vertical: screenWidth * 0.02),
        child: Row(
          children: [
            Container(
              width: screenWidth * 0.09,
              height: screenWidth * 0.09,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(f.$2, size: screenWidth * 0.05, color: Theme.of(context).colorScheme.primary),
            ),
            SizedBox(width: screenWidth * 0.04),
            Text(
              f.$1,
              style: TextStyle(
                fontSize: screenWidth * 0.04,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Icon(Icons.check_circle, size: screenWidth * 0.05, color: Colors.green),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildPackages(SubscriptionProvider sub, double screenWidth) {
    if (sub.packages.isEmpty) {
      return _buildFallbackPackages(context, sub, screenWidth);
    }

    // Savings are computed from the real store prices (never hard-coded), by
    // comparing each plan's monthly-equivalent cost with the priciest one.
    final monthlyCosts = {
      for (final p in sub.packages) p: _monthlyEquivalent(p),
    };
    final knownCosts = monthlyCosts.values.whereType<double>();
    final maxMonthly = knownCosts.isEmpty
        ? null
        : knownCosts.reduce((a, b) => a > b ? a : b);
    final recommended = sub.packages.reduce((a, b) =>
        _periodRank(b.packageType) > _periodRank(a.packageType) ? b : a);

    return Column(
      children: sub.packages.map((package) {
        final product = package.storeProduct;
        final monthly = monthlyCosts[package];
        final savings = (monthly != null && maxMonthly != null && maxMonthly > 0)
            ? ((1 - monthly / maxMonthly) * 100).floor()
            : 0;
        return _buildPackageCard(
          title: _planTitle(package),
          price: product.priceString,
          period: savings >= 5
              ? 'Save $savings% · ${_billingLabel(package)}'
              : _billingLabel(package),
          screenWidth: screenWidth,
          onTap: () => _handlePurchase(sub, package),
          isRecommended:
              sub.packages.length > 1 && identical(package, recommended),
        );
      }).toList(),
    );
  }

  Widget _buildFallbackPackages(
      BuildContext context, SubscriptionProvider sub, double screenWidth) {
    // Shown when RevenueCat offerings couldn't load — the store is
    // unreachable or products aren't set up yet. Never show made-up prices.
    return Padding(
      padding: EdgeInsets.symmetric(vertical: screenWidth * 0.04),
      child: Column(
        children: [
          Icon(Icons.cloud_off, color: Colors.grey.shade500),
          const SizedBox(height: 8),
          Text(
            sub.error ??
                "Subscription plans couldn't be loaded. Check your connection "
                    'and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: sub.loadPackages,
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  static int _periodRank(PackageType type) {
    switch (type) {
      case PackageType.weekly:
        return 1;
      case PackageType.monthly:
        return 2;
      case PackageType.twoMonth:
        return 3;
      case PackageType.threeMonth:
        return 4;
      case PackageType.sixMonth:
        return 5;
      case PackageType.annual:
        return 6;
      default:
        return 0;
    }
  }

  static double? _monthlyEquivalent(Package package) {
    final price = package.storeProduct.price;
    switch (package.packageType) {
      case PackageType.weekly:
        return price * 52 / 12;
      case PackageType.monthly:
        return price;
      case PackageType.twoMonth:
        return price / 2;
      case PackageType.threeMonth:
        return price / 3;
      case PackageType.sixMonth:
        return price / 6;
      case PackageType.annual:
        return price / 12;
      default:
        return null;
    }
  }

  static String _planTitle(Package package) {
    switch (package.packageType) {
      case PackageType.weekly:
        return 'Weekly';
      case PackageType.monthly:
        return 'Monthly';
      case PackageType.twoMonth:
        return '2 Months';
      case PackageType.threeMonth:
        return '3 Months';
      case PackageType.sixMonth:
        return '6 Months';
      case PackageType.annual:
        return 'Yearly';
      case PackageType.lifetime:
        return 'Lifetime';
      default:
        // Play product titles end with " (App Name)"; strip it.
        return package.storeProduct.title.replaceAll(RegExp(r'\s*\(.*\)$'), '');
    }
  }

  static String _billingLabel(Package package) {
    switch (package.packageType) {
      case PackageType.weekly:
        return 'Billed weekly';
      case PackageType.monthly:
        return 'Billed monthly';
      case PackageType.annual:
        return 'Billed yearly';
      case PackageType.lifetime:
        return 'One-time purchase';
      default:
        return 'Cancel anytime';
    }
  }

  Widget _buildPackageCard({
    required String title,
    required String price,
    required String period,
    required double screenWidth,
    required VoidCallback onTap,
    required bool isRecommended,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(screenWidth * 0.04),
        margin: EdgeInsets.only(bottom: screenWidth * 0.03),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRecommended ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
            width: isRecommended ? 2 : 1,
          ),
          color: isRecommended ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.04) : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: screenWidth * 0.042,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isRecommended) ...[
                        SizedBox(width: screenWidth * 0.02),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.02,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'BEST VALUE',
                            style: TextStyle(
                              fontSize: screenWidth * 0.025,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    period,
                    style: TextStyle(
                      fontSize: screenWidth * 0.032,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              price,
              style: TextStyle(
                fontSize: screenWidth * 0.045,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestoreButton(BuildContext context, SubscriptionProvider sub, double screenWidth) {
    return TextButton(
      onPressed: () async {
        final success = await sub.restore();
        if (success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Subscription restored!')),
          );
          Navigator.pop(context);
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No active subscription found')),
          );
        }
      },
      child: Text(
        'Restore Purchase',
        style: TextStyle(
          fontSize: screenWidth * 0.035,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }

  Widget _buildLegalText(double screenWidth) {
    final linkStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: TextStyle(fontSize: screenWidth * 0.03),
    );
    return Column(
      children: [
        Text(
          'Subscriptions renew automatically at the price shown until '
          'cancelled. Cancel anytime in Google Play > Payments & '
          'subscriptions; cancellation takes effect at the end of the '
          'current billing period.',
          style: TextStyle(
            fontSize: screenWidth * 0.028,
            color: Colors.grey.shade500,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              style: linkStyle,
              onPressed: () => openLink(context, AppConstants.termsUrl),
              child: const Text('Terms of Use'),
            ),
            Text('·', style: TextStyle(color: Colors.grey.shade500)),
            TextButton(
              style: linkStyle,
              onPressed: () =>
                  openLink(context, AppConstants.privacyPolicyUrl),
              child: const Text('Privacy Policy'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _handlePurchase(SubscriptionProvider sub, Package package) async {
    final result = await sub.purchase(package);
    if (!mounted) return;
    switch (result) {
      case PurchaseResult.success:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Welcome to FocusFlow Pro!')),
        );
        Navigator.pop(context);
      case PurchaseResult.cancelled:
        // User backed out — no message needed.
        break;
      case PurchaseResult.error:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(sub.error ?? 'Purchase failed. Please try again.'),
          ),
        );
    }
  }
}
