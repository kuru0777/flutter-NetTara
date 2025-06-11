import 'package:flutter/material.dart';

class AppColors {
  // Primary colors
  static const Color primary = Color(0xFF3B82F6);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryDarker = Color(0xFF1E3A8A);

  // Secondary colors
  static const Color emerald = Color(0xFF10B981);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color amber = Color(0xFFF59E0B);
  static const Color red = Color(0xFFEF4444);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color lime = Color(0xFF84CC16);
  static const Color pink = Color(0xFFEC4899);

  // Neutral colors
  static const Color slate900 = Color(0xFF1E293B);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate600 = Color(0xFF64748B);
  static const Color slate400 = Color(0xFF94A3B8);

  // Common gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryDark],
  );

  static const LinearGradient darkPrimaryGradient = LinearGradient(
    colors: [primaryDarker, primary],
  );

  static LinearGradient backgroundGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors:
          isDark
              ? [Colors.grey[900]!, Colors.grey[800]!]
              : [Colors.grey[50]!, Colors.white],
    );
  }

  static LinearGradient appBarGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark ? [primaryDarker, primary] : [primary, primaryDark],
    );
  }
}
