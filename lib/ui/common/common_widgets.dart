import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_styles.dart';

class CommonWidgets {
  // Modern gradient app bar
  static PreferredSizeWidget modernAppBar({
    required String title,
    required bool isDark,
    VoidCallback? onBackPressed,
    List<Widget>? actions,
  }) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      leading:
          onBackPressed != null
              ? Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                  onPressed: onBackPressed,
                ),
              )
              : null,
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
          letterSpacing: 0.5,
        ),
      ),
      actions: actions,
      flexibleSpace: Container(
        decoration: BoxDecoration(gradient: AppColors.appBarGradient(isDark)),
      ),
    );
  }

  // Modern section header
  static Widget sectionHeader({
    required String title,
    required IconData icon,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppStyles.sectionHeader(),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: AppStyles.iconContainer(AppColors.primary),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Text(title, style: AppStyles.sectionTitle(isDark)),
        ],
      ),
    );
  }

  // Modern card container
  static Widget modernCard({
    required Widget child,
    required bool isDark,
    EdgeInsets? padding,
    EdgeInsets? margin,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(vertical: 8),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: AppStyles.modernCard(isDark),
      child: child,
    );
  }

  // Loading card
  static Widget loadingCard(bool isDark) {
    return modernCard(
      isDark: isDark,
      child: const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 2,
        ),
      ),
    );
  }

  // Error card
  static Widget errorCard(String message, bool isDark) {
    return modernCard(
      isDark: isDark,
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.red, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Empty state widget
  static Widget emptyState({
    required String title,
    required String message,
    required IconData icon,
    required bool isDark,
    Color? iconColor,
  }) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(32),
        decoration: AppStyles.modernCard(isDark),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppStyles.iconContainer(
                iconColor ?? AppColors.purple,
              ),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 16),
            Text(title, style: AppStyles.cardTitle(isDark)),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppStyles.cardSubtitle(isDark),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Modern elevated button
  static Widget modernButton({
    required String text,
    required VoidCallback onPressed,
    IconData? icon,
    Color? color,
    bool isLoading = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color ?? AppColors.primary,
            (color ?? AppColors.primary).withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: (color ?? AppColors.primary).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child:
            isLoading
                ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
      ),
    );
  }
}
