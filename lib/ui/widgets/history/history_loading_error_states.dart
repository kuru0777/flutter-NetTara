import 'package:flutter/material.dart';

class HistoryLoadingErrorStates {
  static Widget loading() {
    return const Center(child: CircularProgressIndicator(color: Colors.white));
  }

  static Widget error(Object error, bool isDark) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildErrorIcon(isDark),
            const SizedBox(height: 16),
            _buildErrorTitle(isDark),
            const SizedBox(height: 8),
            _buildErrorMessage(error, isDark),
          ],
        ),
      ),
    );
  }

  static Widget _buildErrorIcon(bool isDark) {
    return Icon(
      Icons.error_outline_rounded,
      size: 48,
      color: isDark ? Colors.red[400] : Colors.red[600],
    );
  }

  static Widget _buildErrorTitle(bool isDark) {
    return Builder(
      builder:
          (context) => Text(
            'Bir Hata Oluştu',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
    );
  }

  static Widget _buildErrorMessage(Object error, bool isDark) {
    return Text(
      'Hata: $error',
      style: TextStyle(
        color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
      ),
      textAlign: TextAlign.center,
    );
  }
}
