import 'package:flutter/material.dart';

class PremiumBadge extends StatelessWidget {
  final double size;
  final VoidCallback? onTap;

  const PremiumBadge({super.key, this.size = 20, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(size * 0.3),
        decoration: BoxDecoration(
          color: Colors.amber.shade100,
          borderRadius: BorderRadius.circular(size * 0.4),
        ),
        child: Icon(
          Icons.workspace_premium,
          size: size,
          color: Colors.amber.shade700,
        ),
      ),
    );
  }
}
