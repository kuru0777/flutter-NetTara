import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/device_model.dart';
import '../../providers/providers.dart';
import '../common/app_colors.dart';
import '../common/common_widgets.dart';
import 'device_card.dart';

class DeviceListView extends ConsumerWidget {
  const DeviceListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDevices = ref.watch(deviceListProvider);
    final scanType = ref.watch(scanTypeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return asyncDevices.when(
      loading:
          () => SliverToBoxAdapter(
            child: CommonWidgets.modernCard(
              isDark: isDark,
              margin: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.radar_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _getLoadingMessage(scanType),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      error:
          (err, stack) => SliverToBoxAdapter(
            child: CommonWidgets.errorCard('Hata: ${err.toString()}', isDark),
          ),
      data: (devices) {
        final trigger = ref.watch(networkScannerTriggerProvider);

        if (devices.isEmpty && trigger > 0) {
          return SliverToBoxAdapter(
            child: CommonWidgets.emptyState(
              title: 'Cihaz Bulunamadı',
              message: 'Ağda hiçbir cihaz bulunamadı',
              icon: Icons.search_off_rounded,
              isDark: isDark,
            ),
          );
        }

        if (devices.isEmpty) {
          return SliverToBoxAdapter(
            child: CommonWidgets.emptyState(
              title: 'Ağ Taraması',
              message: _getInitialMessage(scanType),
              icon: Icons.network_check_rounded,
              isDark: isDark,
              iconColor: AppColors.primary,
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.only(top: 16, bottom: 20),
          sliver: SliverList.builder(
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index];
              return DeviceCard(device: device, isDark: isDark);
            },
          ),
        );
      },
    );
  }

  String _getLoadingMessage(ScanType type) {
    switch (type) {
      case ScanType.simple:
        return 'Yerel ağ taranıyor...';
      case ScanType.advanced:
        return 'Geniş ağ taranıyor...';
      case ScanType.extreme:
        return 'Geniş ağ ve portlar taranıyor...';
    }
  }

  String _getInitialMessage(ScanType type) {
    switch (type) {
      case ScanType.simple:
        return 'Yerel ağı taramak için tarama butonuna tıklayın';
      case ScanType.advanced:
        return 'Geniş ağı taramak için tarama butonuna tıklayın';
      case ScanType.extreme:
        return 'Geniş ağı ve portları taramak için tarama butonuna tıklayın';
    }
  }
}
