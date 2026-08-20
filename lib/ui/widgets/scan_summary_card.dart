import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/device_class.dart';
import '../../models/scan_progress.dart';
import '../../providers/providers.dart';
import '../common/app_colors.dart';
import 'device_card.dart' show DeviceClassChip;
import 'device_icon_resolver.dart';

/// Tarama tamamlandığında bulunan cihazların tür dağılımını özetler.
///
/// "3 kamera, 1 switch bulundu" — kamera montajcısının en çok merak ettiği
/// bilgi. Veri [networkStatsProvider] içinde zaten hesaplanıyordu; bu kart
/// yalnızca görünür kılıyor.
class ScanSummaryCard extends ConsumerWidget {
  const ScanSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(scanControllerProvider);

    // Yalnızca tamamlanmış tarama sonrası, sonuç varken göster.
    if (progress.phase != ScanPhase.completed) {
      return const SizedBox.shrink();
    }

    final stats = ref.watch(networkStatsProvider);
    if (stats.classCounts.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Gözetim cihazları (kamera, NVR, switch) önce ve öne çıkarılmış;
    // gerisi adete göre.
    final entries =
        stats.classCounts.entries.toList()..sort((a, b) {
          if (a.key.isSurveillanceRelated != b.key.isSurveillanceRelated) {
            return a.key.isSurveillanceRelated ? -1 : 1;
          }
          return b.value.compareTo(a.value);
        });

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              isDark
                  ? [AppColors.slate900, AppColors.slate700]
                  : [Colors.white, const Color(0xFFF8FAFC)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.emerald.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.emerald.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.checklist_rounded,
                  size: 16,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _headline(stats),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in entries)
                _ClassCountChip(
                  deviceClass: entry.key,
                  count: entry.value,
                  isDark: isDark,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// "8 cihaz bulundu — 3'ü kamera/switch" gibi tek satırlık özet.
  static String _headline(NetworkStats stats) {
    final surveillance = stats.surveillanceDeviceCount;
    if (surveillance > 0) {
      return '${stats.totalDevices} cihaz bulundu · '
          '$surveillance kamera/switch';
    }
    return '${stats.totalDevices} cihaz bulundu';
  }
}

class _ClassCountChip extends StatelessWidget {
  const _ClassCountChip({
    required this.deviceClass,
    required this.count,
    required this.isDark,
  });

  final DeviceClass deviceClass;
  final int count;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final color = DeviceClassChip.colorFor(deviceClass);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            DeviceIconResolver.iconForClass(deviceClass),
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            deviceClass.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
