import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF6750A4);

  /// Accent colours offered as FocusFlow Pro themes. The first entry is the
  /// default and is always available to free users.
  static const Map<String, Color> accentColors = {
    'Violet': primaryColor,
    'Ocean': Color(0xFF1E88E5),
    'Forest': Color(0xFF2E7D32),
    'Sunset': Color(0xFFEF6C00),
    'Rose': Color(0xFFD81B60),
    'Teal': Color(0xFF00897B),
  };

  static ThemeData lightTheme([Color seed = primaryColor]) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorSchemeSeed: seed,
      scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: Colors.white,
      ),
    );
  }

  static ThemeData darkTheme([Color seed = primaryColor]) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorSchemeSeed: seed,
      scaffoldBackgroundColor: const Color(0xFF121212),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: const Color(0xFF1E1E1E),
      ),
    );
  }
}
