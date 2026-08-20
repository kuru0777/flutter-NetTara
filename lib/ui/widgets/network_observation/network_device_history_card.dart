import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/ip_history_model.dart';
import '../../common/app_colors.dart';

/// Bir cihazın IP geçmişini ve statik/dinamik değerlendirmesini gösterir.
class NetworkDeviceHistoryCard extends StatelessWidget {
  const NetworkDeviceHistoryCard({
    super.key,
    required this.deviceHistory,
    required this.formatter,
  });

  final IpHistory deviceHistory;
  final DateFormat formatter;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _accentFor(deviceHistory.type);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color:
            isDark
                ? Colors.white.withValues(alpha: 0.04)
                : accent.withValues(alpha: 0.06),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, accent, isDark),
            const SizedBox(height: 12),
            _buildAssessment(isDark),
            const SizedBox(height: 12),
            ..._buildIpRecords(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color accent, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_iconFor(deviceHistory.type), color: accent, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                deviceHistory.displayName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                deviceHistory.macAddress,
                style: TextStyle(
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            deviceHistory.type.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  /// Değerlendirmenin güvenilirliğini ve dayandığı gözlem süresini gösterir.
  ///
  /// Eski sürüm yalnızca "Dinamik"/"Statik" yazıyordu; kullanıcı bu kararın
  /// tek bir gözleme mi yoksa aylarca süren takibe mi dayandığını göremiyordu.
  Widget _buildAssessment(bool isDark) {
    final window = deviceHistory.observationWindow;
    final windowText =
        window.inDays >= 1 ? '${window.inDays} gün' : '${window.inHours} saat';

    return Row(
      children: [
        Icon(
          Icons.insights_rounded,
          size: 14,
          color: isDark ? AppColors.slate400 : AppColors.slate600,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${deviceHistory.confidence.label} · $windowText gözlem · '
            '${deviceHistory.distinctIpCount} farklı IP',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildIpRecords(bool isDark) {
    return deviceHistory.ipRecords.map((record) {
      final isCurrent = record.ip == deviceHistory.currentIp;

      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color:
                isCurrent
                    ? AppColors.emerald.withValues(alpha: 0.5)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.grey.shade200),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.router_rounded,
              size: 16,
              color: isCurrent ? AppColors.emerald : AppColors.slate400,
            ),
            const SizedBox(width: 8),
            Text(
              record.ip,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            if (isCurrent) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.check_circle_rounded,
                size: 12,
                color: AppColors.emerald,
              ),
            ],
            const Spacer(),
            Text(
              '${record.observationCount}× · '
              '${formatter.format(record.lastSeen)}',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? AppColors.slate400 : AppColors.slate600,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  static Color _accentFor(IpAddressType type) {
    switch (type) {
      case IpAddressType.dynamic:
        return AppColors.amber;
      case IpAddressType.static:
        return AppColors.emerald;
      case IpAddressType.unknown:
        return AppColors.slate600;
    }
  }

  static IconData _iconFor(IpAddressType type) {
    switch (type) {
      case IpAddressType.dynamic:
        return Icons.shuffle_rounded;
      case IpAddressType.static:
        return Icons.lock_rounded;
      case IpAddressType.unknown:
        return Icons.help_outline_rounded;
    }
  }
}
