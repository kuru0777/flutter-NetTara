import 'package:flutter/material.dart';

import '../../models/device_class.dart';
import '../../models/device_model.dart';

/// Cihaz sınıfına göre ikon ve renk seçer.
///
/// Eski sürümde üretici anahtar kelimeleri ve port listeleri bu dosyaya
/// gömülüydü ve yalnızca ikon seçmeye yarıyordu. Artık tanıma işi
/// `assets/fingerprints.json` kataloğuna ve `DeviceClassifier`'a ait;
/// burası sadece sonucu görselleştirir.
class DeviceIconResolver {
  const DeviceIconResolver._();

  static IconData getIconForDevice(Device device) =>
      iconForClass(device.classification.deviceClass);

  static IconData iconForClass(DeviceClass deviceClass) {
    switch (deviceClass) {
      case DeviceClass.ipCamera:
        return Icons.videocam_rounded;
      case DeviceClass.nvr:
        return Icons.video_library_rounded;
      case DeviceClass.managedSwitch:
        return Icons.hub_rounded;
      case DeviceClass.router:
        return Icons.router_rounded;
      case DeviceClass.accessPoint:
        return Icons.wifi_tethering_rounded;
      case DeviceClass.printer:
        return Icons.print_rounded;
      case DeviceClass.nas:
        return Icons.storage_rounded;
      case DeviceClass.voipPhone:
        return Icons.phone_in_talk_rounded;
      case DeviceClass.computer:
        return Icons.computer_rounded;
      case DeviceClass.mobileDevice:
        return Icons.smartphone_rounded;
      case DeviceClass.mediaDevice:
        return Icons.tv_rounded;
      case DeviceClass.smartHome:
        return Icons.lightbulb_rounded;
      case DeviceClass.ups:
        return Icons.battery_charging_full_rounded;
      case DeviceClass.industrial:
        return Icons.precision_manufacturing_rounded;
      case DeviceClass.virtualMachine:
        return Icons.dns_rounded;
      case DeviceClass.unknown:
        return Icons.devices_other_rounded;
    }
  }
}
