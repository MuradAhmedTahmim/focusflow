import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/subscription_provider.dart';
import '../screens/paywall_screen.dart';

class PaywallHelper {
  static bool isPremium(BuildContext context) {
    return context.read<SubscriptionProvider>().isPremium;
  }

  static void showPaywallIfNeeded(BuildContext context, {VoidCallback? onPremium}) {
    final sub = context.read<SubscriptionProvider>();
    if (sub.isPremium) {
      onPremium?.call();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PaywallScreen()),
    );
  }

  static Widget premiumBadge({double size = 16}) {
    return Container(
      padding: EdgeInsets.all(size * 0.25),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(size * 0.4),
      ),
      child: Icon(
        Icons.lock,
        size: size,
        color: Colors.amber.shade700,
      ),
    );
  }
}
