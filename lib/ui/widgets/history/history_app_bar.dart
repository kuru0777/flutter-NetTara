import 'package:flutter/material.dart';

class HistoryAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isDark;
  final VoidCallback onBackPressed;
  final VoidCallback onClearPressed;

  /// Karşılaştırma ekranını açar. Null ise buton gizlenir (ör. <2 tarama).
  final VoidCallback? onComparePressed;

  const HistoryAppBar({
    super.key,
    required this.isDark,
    required this.onBackPressed,
    required this.onClearPressed,
    this.onComparePressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      leading: _buildLeadingButton(),
      title: const Text(
        'Tarama Geçmişi',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
          letterSpacing: 0.5,
        ),
      ),
      actions: [
        if (onComparePressed != null)
          _buildIconButton(
            icon: Icons.compare_arrows_rounded,
            tooltip: 'Taramaları Karşılaştır',
            onPressed: onComparePressed!,
          ),
        _buildActionButton(),
      ],
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors:
                isDark
                    ? [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)]
                    : [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)],
          ),
        ),
      ),
    );
  }

  Widget _buildLeadingButton() {
    return Container(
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
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: onBackPressed,
      ),
    );
  }

  Widget _buildActionButton() {
    return _buildIconButton(
      icon: Icons.delete_forever_rounded,
      tooltip: 'Tüm Geçmişi Sil',
      onPressed: onClearPressed,
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Container(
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
        icon: Icon(icon, color: Colors.white),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
