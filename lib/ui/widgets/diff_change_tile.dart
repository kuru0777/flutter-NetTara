import 'package:flutter/material.dart';

import '../../services/scan_diff_service.dart';
import '../common/app_colors.dart';

/// Bir [ChangeKind] için ikon. Hem değişiklik şeridi hem karşılaştırma
/// ekranı bu eşlemeyi kullanır.
IconData iconForChangeKind(ChangeKind kind) {
  switch (kind) {
    case ChangeKind.appeared:
      return Icons.add_circle_outline_rounded;
    case ChangeKind.disappeared:
      return Icons.remove_circle_outline_rounded;
    case ChangeKind.ipChanged:
      return Icons.swap_horiz_rounded;
    case ChangeKind.portsOpened:
      return Icons.lock_open_rounded;
    case ChangeKind.portsClosed:
      return Icons.lock_outline_rounded;
  }
}

/// Bir [ChangeKind] için vurgu rengi.
Color colorForChangeKind(ChangeKind kind) {
  switch (kind) {
    case ChangeKind.appeared:
      return AppColors.amber;
    case ChangeKind.disappeared:
      return AppColors.slate600;
    case ChangeKind.ipChanged:
      return AppColors.primary;
    case ChangeKind.portsOpened:
      return AppColors.red;
    case ChangeKind.portsClosed:
      return AppColors.emerald;
  }
}

/// Tek bir cihaz değişikliğini satır olarak gösterir.
class DiffChangeTile extends StatelessWidget {
  const DiffChangeTile({
    super.key,
    required this.change,
    required this.isDark,
    this.dense = false,
  });

  final DeviceChange change;
  final bool isDark;

  /// Şerit içinde kompakt (ikon + tek satır); ekran içinde kartlı.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = colorForChangeKind(change.kind);

    if (dense) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(iconForChangeKind(change.kind), size: 14, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                change.summary,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(iconForChangeKind(change.kind), size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  change.kind.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  change.summary,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
