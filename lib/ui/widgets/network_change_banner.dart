import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/scan_diff_service.dart';
import '../../providers/providers.dart';
import '../common/app_colors.dart';
import 'diff_change_tile.dart';

/// Son iki tarama arasındaki değişiklikleri özetleyen uyarı şeridi.
///
/// README bu özelliği ("Ağa katılan yeni cihazları tespit etme") mevcut
/// gibi anlatıyordu; artık gerçekten çalışıyor.
class NetworkChangeBanner extends ConsumerWidget {
  const NetworkChangeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diff = ref.watch(scanDiffProvider).valueOrNull;
    if (diff == null || diff.isEmpty) return const SizedBox.shrink();

    final noteworthy = diff.noteworthy;
    if (noteworthy.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasNewDevices = diff.appeared.isNotEmpty;
    final accent = hasNewDevices ? AppColors.amber : AppColors.primary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Theme(
        // ExpansionTile'ın varsayılan ayırıcı çizgilerini gizle.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: Icon(
            hasNewDevices
                ? Icons.notification_important_rounded
                : Icons.change_circle_outlined,
            color: accent,
          ),
          title: Text(
            _headline(diff),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: accent,
            ),
          ),
          subtitle: Text(
            'Önceki taramaya göre ${diff.changes.length} değişiklik',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
          children: [
            for (final change in diff.changes.take(12))
              DiffChangeTile(change: change, isDark: isDark, dense: true),
            if (diff.changes.length > 12)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  've ${diff.changes.length - 12} değişiklik daha',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _headline(ScanDiff diff) {
    final newCount = diff.appeared.length;
    final goneCount = diff.disappeared.length;

    if (newCount > 0 && goneCount > 0) {
      return '$newCount yeni cihaz, $goneCount cihaz ayrıldı';
    }
    if (newCount > 0) {
      return '$newCount yeni cihaz ağa katıldı';
    }
    if (goneCount > 0) {
      return '$goneCount cihaz artık yanıt vermiyor';
    }
    return 'Ağda değişiklik var';
  }
}
