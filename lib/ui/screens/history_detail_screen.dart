import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/scan_history_model.dart';
import '../common/app_colors.dart';
import '../widgets/export_button.dart';
import '../widgets/history/history_detail_header.dart';
import '../widgets/history/history_empty_state.dart';
import '../widgets/history/history_device_card.dart';

class HistoryDetailScreen extends ConsumerWidget {
  final ScanHistoryEntry entry;

  const HistoryDetailScreen({super.key, required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      floatingActionButton:
          entry.devices.isEmpty
              ? null
              : FloatingActionButton.extended(
                onPressed:
                    () => showExportSheet(
                      context,
                      ref,
                      devices: entry.devices,
                      scanDate: entry.scanDate,
                      scanType: entry.scanType,
                    ),
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Rapor Al'),
              ),
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.backgroundGradient(isDark),
        ),
        child: CustomScrollView(
          slivers: [
            HistoryDetailHeader(entry: entry, isDark: isDark),
            if (entry.devices.isEmpty)
              HistoryEmptyState(isDark: isDark)
            else
              _buildDeviceList(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceList(bool isDark) {
    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList.builder(
        itemCount: entry.devices.length,
        itemBuilder: (context, index) {
          final device = entry.devices[index];
          return HistoryDeviceCard(device: device, isDark: isDark);
        },
      ),
    );
  }
}
