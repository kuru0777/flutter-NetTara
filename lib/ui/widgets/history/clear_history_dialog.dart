import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/providers.dart';

class ClearHistoryDialog {
  static void show(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (BuildContext context) => _ClearHistoryDialogContent(ref: ref),
    );
  }
}

class _ClearHistoryDialogContent extends StatelessWidget {
  final WidgetRef ref;

  const _ClearHistoryDialogContent({required this.ref});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Geçmişi Temizle',
        style: TextStyle(
          color: isDark ? Colors.white : const Color(0xFF1E293B),
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Text(
        'Tüm tarama geçmişi ve ağ gözlem verileri kalıcı olarak silinecektir. Emin misiniz?',
        style: TextStyle(
          color: isDark ? Colors.grey[300] : const Color(0xFF64748B),
        ),
      ),
      actions: [
        _buildCancelButton(context, isDark),
        _buildDeleteButton(context),
      ],
    );
  }

  Widget _buildCancelButton(BuildContext context, bool isDark) {
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: isDark ? Colors.grey[400] : const Color(0xFF64748B),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      ),
      onPressed: () => Navigator.of(context).pop(),
      child: const Text('İptal'),
    );
  }

  Widget _buildDeleteButton(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
        onPressed: () => _onDeletePressed(context),
        child: const Text('Sil'),
      ),
    );
  }

  Future<void> _onDeletePressed(BuildContext context) async {
    await ref.read(historyServiceProvider).clearAllHistory();
    ref.invalidate(scanHistoryProvider);
    ref.invalidate(ipHistoryProvider);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }
}
