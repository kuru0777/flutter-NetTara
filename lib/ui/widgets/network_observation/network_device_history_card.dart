import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/ip_history_model.dart';

class NetworkDeviceHistoryCard extends StatelessWidget {
  final IpHistory deviceHistory;
  final DateFormat formatter;

  const NetworkDeviceHistoryCard({
    super.key,
    required this.deviceHistory,
    required this.formatter,
  });

  @override
  Widget build(BuildContext context) {
    final isDynamic = deviceHistory.type == IpAddressType.dynamic;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              isDynamic
                  ? [Colors.orange.shade50, Colors.amber.shade50]
                  : [Colors.green.shade50, Colors.green.shade50],
        ),
        border: Border.all(
          color: isDynamic ? Colors.orange.shade200 : Colors.green.shade200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDynamic ? Colors.orange.shade100 : Colors.green.shade100)
                .withOpacity(0.5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(isDynamic),
            const SizedBox(height: 16),
            ..._buildIpRecords(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDynamic) {
    return Row(
      children: [
        _buildIcon(isDynamic),
        const SizedBox(width: 12),
        Expanded(child: _buildDeviceInfo()),
        _buildTypeBadge(isDynamic),
      ],
    );
  }

  Widget _buildIcon(bool isDynamic) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDynamic ? Colors.orange.shade100 : Colors.green.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        isDynamic ? Icons.shuffle_rounded : Icons.lock_rounded,
        color: isDynamic ? Colors.orange.shade700 : Colors.green.shade700,
        size: 20,
      ),
    );
  }

  Widget _buildDeviceInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          deviceHistory.vendor,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          deviceHistory.macAddress,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 12,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildTypeBadge(bool isDynamic) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDynamic ? Colors.orange.shade600 : Colors.green.shade600,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isDynamic ? 'Dinamik' : 'Statik',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  List<Widget> _buildIpRecords() {
    return deviceHistory.ipRecords.map((record) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200, width: 1),
        ),
        child: Row(
          children: [
            Icon(Icons.router_rounded, size: 16, color: Colors.grey.shade600),
            const SizedBox(width: 8),
            Text(
              record.ip,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            Text(
              'Son: ${formatter.format(record.lastSeen)}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }).toList();
  }
}
