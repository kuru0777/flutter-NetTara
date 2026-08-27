import 'package:flutter/material.dart';

import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../utils/device_color_utils.dart';
import '../../utils/port_service_mapper.dart';
import '../common/app_colors.dart';
import '../common/app_styles.dart';
import 'device_icon_resolver.dart';
import 'device_detail_sheet.dart';

class DeviceCard extends StatelessWidget {
  const DeviceCard({
    super.key,
    required this.device,
    required this.isDark,
    this.onLabelChanged,
    this.onTap,
    this.selected = false,
  });

  final Device device;
  final bool isDark;

  /// Kullanıcı cihaza etiket/not girdiğinde çağrılır.
  final void Function(String? label, String? note)? onLabelChanged;

  /// Verilirse karta dokunma bunu çağırır (masaüstünde: sağ panelde seç).
  /// Null ise varsayılan davranış: detayı alttan açılan sayfada gösterir.
  final VoidCallback? onTap;

  /// Master-detail panelinde seçili kart vurgulanır.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final deviceColor = DeviceColorUtils.colorForVendor(device.vendor);
    final risk = PortServiceMapper.assessDevice(device.openPorts);

    return Container(
      margin: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
      decoration:
          selected
              ? AppStyles.modernCard(
                isDark,
              ).copyWith(border: Border.all(color: AppColors.primary, width: 2))
              : AppStyles.modernCard(isDark),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap ?? () => _openDetails(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DeviceAvatar(
                  device: device,
                  color: deviceColor,
                  isOnline: device.isOnline,
                ),
                const SizedBox(width: 16),
                Expanded(child: _DeviceSummary(device: device, isDark: isDark)),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (risk != RiskLevel.none) RiskBadge(risk: risk),
                    const SizedBox(height: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: isDark ? Colors.white38 : AppColors.slate400,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (_) =>
              DeviceDetailSheet(device: device, onLabelChanged: onLabelChanged),
    );
  }
}

class _DeviceAvatar extends StatelessWidget {
  const _DeviceAvatar({
    required this.device,
    required this.color,
    required this.isOnline,
  });

  final Device device;
  final Color color;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: AppStyles.iconContainer(
            // Yanıt vermeyen cihazlar soluk gösterilir.
            isOnline ? color : color.withValues(alpha: 0.4),
          ),
          child: Icon(
            DeviceIconResolver.getIconForDevice(device),
            color: Colors.white,
            size: 24,
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: isOnline ? AppColors.emerald : AppColors.slate400,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).scaffoldBackgroundColor,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceSummary extends StatelessWidget {
  const _DeviceSummary({required this.device, required this.isDark});

  final Device device;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final hasCustomName = device.label != null || device.hostname != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                device.ip,
                style: AppStyles.cardTitle(isDark),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (device.responseTimeMs != null) ...[
              const SizedBox(width: 8),
              Text(
                '${device.responseTimeMs} ms',
                style: AppStyles.caption(isDark),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),

        // Etiket veya hostname varsa üretici yerine onu öne çıkar.
        Text(
          hasCustomName
              ? device.displayName
              : (device.vendor != 'Bilinmiyor'
                  ? device.vendor
                  : 'Bilinmeyen Üretici'),
          style: AppStyles.cardSubtitle(isDark),
          overflow: TextOverflow.ellipsis,
        ),

        if (hasCustomName && device.vendor != 'Bilinmiyor') ...[
          const SizedBox(height: 2),
          Text(device.vendor, style: AppStyles.caption(isDark)),
        ],

        // MAC okunamayan platformlarda (ör. Android) boş bir "MAC: —"
        // satırı göstermek yerine satırı tamamen gizle; kısıtın nedeni
        // ana ekrandaki PlatformNoticeBanner'da açıklanıyor.
        if (device.mac.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text('MAC: ${device.mac}', style: AppStyles.caption(isDark)),
        ],

        if (!device.isOnline) ...[
          const SizedBox(height: 6),
          _InfoChip(
            icon: Icons.cloud_off_rounded,
            text: 'ARP kaydı var, yanıt vermiyor',
            color: AppColors.slate600,
          ),
        ],

        if (!device.classification.isUnknown) ...[
          const SizedBox(height: 6),
          DeviceClassChip(classification: device.classification),
        ],

        if (device.openPorts.isNotEmpty) ...[
          const SizedBox(height: 8),
          _PortsRow(ports: device.openPorts, isDark: isDark),
        ],
      ],
    );
  }
}

class _PortsRow extends StatelessWidget {
  const _PortsRow({required this.ports, required this.isDark});

  final List<int> ports;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children:
          ports.map((port) {
            final info = PortServiceMapper.lookup(port);
            final color = _colorForRisk(info?.risk ?? PortRisk.informational);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Text(
                info?.label ?? port.toString(),
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
    );
  }

  static Color _colorForRisk(PortRisk risk) {
    switch (risk) {
      case PortRisk.informational:
        return AppColors.primary;
      case PortRisk.low:
        return AppColors.cyan;
      case PortRisk.medium:
        return AppColors.amber;
      case PortRisk.high:
        return AppColors.red;
    }
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        // Dar kartlarda (masaüstünde çok sütun ya da dar telefon) metnin
        // taşmaması için esnek; sığmazsa "…" ile kısaltılır.
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 11, color: color),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Cihaz türünü ve tespit güvenini gösteren rozet.
class DeviceClassChip extends StatelessWidget {
  const DeviceClassChip({super.key, required this.classification});

  final DeviceClassification classification;

  @override
  Widget build(BuildContext context) {
    final color = colorFor(classification.deviceClass);
    // Protokol doğrulaması olan sonuçlar dolu, tahminler kenarlıklı.
    final confirmed = classification.confidence.isEvidenceBased;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: confirmed ? 0.9 : 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            DeviceIconResolver.iconForClass(classification.deviceClass),
            size: 11,
            color: confirmed ? Colors.white : color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              confirmed
                  ? classification.deviceClass.label
                  : '${classification.deviceClass.label} · '
                      '${classification.confidence.label}',
              style: TextStyle(
                color: confirmed ? Colors.white : color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  static Color colorFor(DeviceClass deviceClass) {
    switch (deviceClass) {
      case DeviceClass.ipCamera:
      case DeviceClass.nvr:
        return AppColors.purple;
      case DeviceClass.managedSwitch:
      case DeviceClass.router:
      case DeviceClass.accessPoint:
        return AppColors.primary;
      case DeviceClass.printer:
      case DeviceClass.nas:
        return AppColors.cyan;
      case DeviceClass.voipPhone:
      case DeviceClass.computer:
      case DeviceClass.mobileDevice:
        return AppColors.emerald;
      case DeviceClass.mediaDevice:
      case DeviceClass.smartHome:
        return AppColors.pink;
      case DeviceClass.ups:
      case DeviceClass.industrial:
        return AppColors.amber;
      case DeviceClass.virtualMachine:
        return AppColors.slate600;
      case DeviceClass.unknown:
        return AppColors.slate400;
    }
  }
}

/// Cihazın risk seviyesini gösteren rozet.
class RiskBadge extends StatelessWidget {
  const RiskBadge({super.key, required this.risk, this.compact = true});

  final RiskLevel risk;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = colorFor(risk);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconFor(risk), size: compact ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            risk.label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  static Color colorFor(RiskLevel risk) {
    switch (risk) {
      case RiskLevel.none:
        return AppColors.emerald;
      case RiskLevel.low:
        return AppColors.cyan;
      case RiskLevel.medium:
        return AppColors.amber;
      case RiskLevel.high:
        return AppColors.red;
    }
  }

  static IconData iconFor(RiskLevel risk) {
    switch (risk) {
      case RiskLevel.none:
        return Icons.verified_user_rounded;
      case RiskLevel.low:
        return Icons.shield_outlined;
      case RiskLevel.medium:
        return Icons.warning_amber_rounded;
      case RiskLevel.high:
        return Icons.gpp_maybe_rounded;
    }
  }
}
