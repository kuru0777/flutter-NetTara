import 'package:flutter/material.dart';

class HistoryListEmptyState extends StatelessWidget {
  final bool isDark;

  const HistoryListEmptyState({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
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
            _buildIcon(),
            const SizedBox(height: 24),
            _buildTitle(context),
            const SizedBox(height: 8),
            _buildSubtitle(),
          ],
        ),
      ),
    );
  }

  Widget _buildIcon() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.history_rounded, size: 48, color: Colors.white),
    );
  }

  Widget _buildTitle(BuildContext context) {
    return Text(
      'Henüz Tarama Yok',
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: isDark ? Colors.white : const Color(0xFF1E293B),
      ),
    );
  }

  Widget _buildSubtitle() {
    return Text(
      'İlk ağ taramanızı yapmak için ana sayfaya dönün',
      style: TextStyle(
        color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
      ),
      textAlign: TextAlign.center,
    );
  }
}
