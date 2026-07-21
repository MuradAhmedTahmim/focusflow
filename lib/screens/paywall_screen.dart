import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../providers/subscription_provider.dart';
import '../config/theme.dart';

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
                colors: [AppTheme.primaryColor, AppTheme.primaryColor.withValues(alpha: 0.7)],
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
      ('Detailed Stats & Charts', Icons.bar_chart),
      ('Focus Streak Tracking', Icons.local_fire_department),
      ('Dark & Custom Themes', Icons.palette),
      ('Ambient Sounds', Icons.music_note),
      ('Custom Timer Durations', Icons.tune),
      ('Unlimited Categories', Icons.category),
      ('Cloud Sync', Icons.cloud_sync),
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
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(f.$2, size: screenWidth * 0.05, color: AppTheme.primaryColor),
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

    return Column(
      children: sub.packages.map((package) {
        final product = package.storeProduct;
        return _buildPackageCard(
          title: product.title,
          price: product.priceString,
          period: _getPeriodLabel(package),
          screenWidth: screenWidth,
          onTap: () => _handlePurchase(sub, package),
          isRecommended: package.packageType == PackageType.monthly,
        );
      }).toList(),
    );
  }

  Widget _buildFallbackPackages(
      BuildContext context, SubscriptionProvider sub, double screenWidth) {
    // Shown when RevenueCat offerings couldn't load — either the SDK isn't
    // configured yet (placeholder key) or the store is unreachable. Tapping a
    // card explains why purchasing isn't available rather than doing nothing.
    void unavailable() {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(sub.purchasesAvailable
              ? 'Subscriptions are temporarily unavailable. Please try again later.'
              : 'In-app purchases aren\'t set up yet. Check back soon!'),
        ),
      );
    }

    return Column(
      children: [
        _buildPackageCard(
          title: 'Weekly',
          price: '\$2.99/week',
          period: 'Cancel anytime',
          screenWidth: screenWidth,
          onTap: unavailable,
          isRecommended: false,
        ),
        SizedBox(height: screenWidth * 0.03),
        _buildPackageCard(
          title: 'Monthly',
          price: '\$7.99/month',
          period: 'Best value — save 33%',
          screenWidth: screenWidth,
          onTap: unavailable,
          isRecommended: true,
        ),
      ],
    );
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
            color: isRecommended ? AppTheme.primaryColor : Colors.grey.shade300,
            width: isRecommended ? 2 : 1,
          ),
          color: isRecommended ? AppTheme.primaryColor.withValues(alpha: 0.04) : null,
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
                            color: AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'BEST',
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
                color: AppTheme.primaryColor,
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
    return Text(
      'Subscription automatically renews unless auto-renew is turned off at least '
      '24 hours before the end of the current period. Your account will be charged '
      'for renewal within 24 hours prior to the end of the current period. You can '
      'manage and cancel your subscriptions in your App Store or Google Play settings.',
      style: TextStyle(
        fontSize: screenWidth * 0.028,
        color: Colors.grey.shade500,
        height: 1.4,
      ),
      textAlign: TextAlign.center,
    );
  }

  String _getPeriodLabel(Package package) {
    switch (package.packageType) {
      case PackageType.weekly:
        return 'Cancel anytime';
      case PackageType.monthly:
        return 'Best value — save 33%';
      case PackageType.annual:
        return 'Best value — save 60%';
      default:
        return '';
    }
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
