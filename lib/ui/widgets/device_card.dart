import 'package:flutter/material.dart';
import '../../models/device_model.dart';
import '../../utils/port_service_mapper.dart';
import '../common/app_colors.dart';
import '../common/app_styles.dart';
import 'device_icon_resolver.dart';

class DeviceCard extends StatelessWidget {
  final Device device;
  final bool isDark;

  const DeviceCard({super.key, required this.device, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final openPortsText = PortServiceMapper.getPortsAsText(device.openPorts);
    final deviceColor = _getDeviceColor(device.vendor);

    return Container(
      margin: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
      decoration: AppStyles.modernCard(isDark),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: AppStyles.iconContainer(deviceColor),
              child: Icon(
                DeviceIconResolver.getIconForDevice(device),
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(device.ip, style: AppStyles.cardTitle(isDark)),
                  const SizedBox(height: 4),
                  Text(
                    device.vendor != 'Bilinmiyor'
                        ? device.vendor
                        : 'Bilinmeyen Üretici',
                    style: AppStyles.cardSubtitle(isDark),
                  ),
                  const SizedBox(height: 2),
                  Text('MAC: ${device.mac}', style: AppStyles.caption(isDark)),
                  if (openPortsText.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            isDark
                                ? AppColors.primary.withOpacity(0.1)
                                : AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.open_in_browser_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              openPortsText,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color:
                    isDark
                        ? Colors.white.withOpacity(0.1)
                        : AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: isDark ? Colors.white70 : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getDeviceColor(String vendor) {
    final colors = [
      AppColors.primary,
      AppColors.emerald,
      AppColors.purple,
      AppColors.amber,
      AppColors.red,
      AppColors.cyan,
      AppColors.lime,
      AppColors.pink,
    ];

    final vendorHash = vendor.hashCode;
    return colors[vendorHash.abs() % colors.length];
  }
}
