import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ip_scanner_app/services/settings_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../models/ip_history_model.dart';
import '../models/scan_history_model.dart';
import '../services/history_service.dart';
import '../models/device_model.dart';
import '../services/mac_vendor_service.dart';
import '../services/network_scan_service.dart';

part 'providers.g.dart';

final settingsServiceProvider = FutureProvider<SettingsService>((ref) async {
  final service = SettingsService();
  await service.init();
  return service;
});
final macVendorServiceProvider = Provider((ref) => MacVendorService());
final historyServiceProvider = Provider((ref) => HistoryService());

final networkScanServiceProvider = Provider((ref) {
  final settingsService = ref.watch(settingsServiceProvider).value;

  if (settingsService == null) {
    throw Exception('Settings Service is not yet available.');
  }

  return NetworkScanService(
    ref.watch(macVendorServiceProvider),
    ref.watch(historyServiceProvider),
    settingsService,
  );
});

@Riverpod(keepAlive: true)
class ThemeModeController extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final settingsService = await ref.watch(settingsServiceProvider.future);
    return settingsService.getThemeMode();
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final settingsService = await ref.read(settingsServiceProvider.future);
      await settingsService.setThemeMode(themeMode);
      return themeMode;
    });
  }
}

final scanTypeProvider = StateProvider<ScanType>((ref) => ScanType.simple);
final networkScannerTriggerProvider = StateProvider<int>((ref) => 0);
final scanHistoryProvider = FutureProvider<List<ScanHistoryEntry>>((ref) async {
  return ref.watch(historyServiceProvider).getScanHistory();
});

final ipHistoryProvider = FutureProvider<List<IpHistory>>((ref) async {
  final history = await ref.watch(historyServiceProvider).getIpHistory();
  history.sort((a, b) {
    int vendorComp = a.vendor.compareTo(b.vendor);
    if (vendorComp != 0) return vendorComp;
    return a.macAddress.compareTo(b.macAddress);
  });
  return history;
});

final deviceListProvider = FutureProvider.autoDispose<List<Device>>((
  ref,
) async {
  final trigger = ref.watch(networkScannerTriggerProvider);
  if (trigger == 0) {
    return [];
  }
  await ref.watch(macVendorServiceProvider).initialize();
  final scanType = ref.read(scanTypeProvider);
  final devices = await ref
      .read(networkScanServiceProvider)
      .scanNetwork(scanType);

  ref.invalidate(scanHistoryProvider);
  ref.invalidate(ipHistoryProvider);

  return devices;
});
