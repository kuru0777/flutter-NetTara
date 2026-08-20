import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppStyles {
  // Card decorations
  static BoxDecoration modernCard(bool isDark) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors:
            isDark
                ? [AppColors.slate900, AppColors.slate700]
                : [Colors.white, const Color(0xFFF8FAFC)],
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color:
              isDark
                  ? Colors.black.withValues(alpha: 0.3)
                  : Colors.grey.withValues(alpha: 0.1),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  static BoxDecoration sectionHeader() {
    return BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.primary.withValues(alpha: 0.1),
          AppColors.primaryDark.withValues(alpha: 0.05),
        ],
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: AppColors.primary.withValues(alpha: 0.2),
        width: 1,
      ),
    );
  }

  static BoxDecoration iconContainer(Color color) {
    return BoxDecoration(
      gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.8)]),
      borderRadius: BorderRadius.circular(12),
    );
  }

  static BoxDecoration glassContainer() {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1),
    );
  }

  // Text styles
  static TextStyle sectionTitle(bool isDark) {
    return TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: isDark ? Colors.white : AppColors.slate900,
    );
  }

  static TextStyle cardTitle(bool isDark) {
    return TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: isDark ? Colors.white : AppColors.slate900,
    );
  }

  static TextStyle cardSubtitle(bool isDark) {
    return TextStyle(
      color: isDark ? Colors.grey[300] : AppColors.slate600,
      fontWeight: FontWeight.w500,
    );
  }

  static TextStyle caption(bool isDark) {
    return TextStyle(
      color: isDark ? Colors.grey[400] : AppColors.slate400,
      fontSize: 12,
      fontFamily: 'monospace',
    );
  }
}
