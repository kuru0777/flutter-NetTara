import 'package:flutter/material.dart';
import '../../../models/device_model.dart';
import '../../../utils/port_service_mapper.dart';
import '../../../utils/device_color_utils.dart';
import '../device_icon_resolver.dart';

class HistoryDeviceCard extends StatelessWidget {
  final Device device;
  final bool isDark;

  const HistoryDeviceCard({
    super.key,
    required this.device,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final openPortsText = PortServiceMapper.formatPorts(device.openPorts);
    final deviceColor = DeviceColorUtils.colorForVendor(device.vendor);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              isDark
                  ? [const Color(0xFF1E293B), const Color(0xFF334155)]
                  : [Colors.white, const Color(0xFFF8FAFC)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:
                isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _buildDeviceIcon(deviceColor),
            const SizedBox(width: 16),
            Expanded(child: _buildDeviceInfo(openPortsText)),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceIcon(Color deviceColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [deviceColor, deviceColor.withValues(alpha: 0.8)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        DeviceIconResolver.getIconForDevice(device),
        color: Colors.white,
        size: 24,
      ),
    );
  }

  Widget _buildDeviceInfo(String openPortsText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDeviceHeader(),
        const SizedBox(height: 6),
        _buildVendorInfo(),
        const SizedBox(height: 4),
        _buildMacAddress(),
        if (openPortsText.isNotEmpty) ...[
          const SizedBox(height: 8),
          _buildOpenPorts(openPortsText),
        ],
      ],
    );
  }

  Widget _buildDeviceHeader() {
    return Builder(
      builder:
          (context) => Text(
            device.ip,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
    );
  }

  Widget _buildVendorInfo() {
    return Text(
      device.vendor != 'Bilinmiyor' ? device.vendor : 'Bilinmeyen Üretici',
      style: TextStyle(
        color: isDark ? Colors.grey[300] : const Color(0xFF64748B),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildMacAddress() {
    return Row(
      children: [
        Icon(
          Icons.computer_rounded,
          size: 12,
          color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
        ),
        const SizedBox(width: 4),
        Text(
          device.mac,
          style: TextStyle(
            color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
            fontSize: 12,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildOpenPorts(String openPortsText) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color:
            isDark
                ? Colors.blue.withValues(alpha: 0.1)
                : const Color(0xFF3B82F6).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.open_in_browser_rounded,
            size: 14,
            color: Color(0xFF3B82F6),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              openPortsText,
              style: const TextStyle(
                color: Color(0xFF3B82F6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
