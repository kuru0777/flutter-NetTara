import 'package:flutter/material.dart';

import '../../models/device_model.dart';

class DeviceIconResolver {
  DeviceIconResolver._();

  static final _cameraVendorKeywords = [
    'hikvision',
    'dahua',
    'axis',
    'uniview',
    'vivotek',
    'avigilon',
    'hanwha',
  ];

  static final _routerVendorKeywords = [
    'tp-link',
    'zyxel',
    'netgear',
    'cisco',
    'linksys',
    'asus',
    'asustek',
    'ubiquiti',
    'd-link',
  ];

  static final _printerVendorKeywords = [
    'hp',
    'hewlett',
    'epson',
    'canon',
    'xerox',
    'brother',
    'kyocera',
  ];

  static IconData getIconForDevice(Device device) {
    for (final port in device.openPorts) {
      switch (port) {
        case 554: // RTSP
        case 8899: // ONVIF
          return Icons.videocam;
        case 631: // IPP
        case 9100: // JetDirect
          return Icons.print;
        case 80: // HTTP
        case 443: // HTTPS
          break;
      }
    }

    // 2. Vendor-based detection (good fallback)
    final vendor = device.vendor.toLowerCase();
    if (_cameraVendorKeywords.any((keyword) => vendor.contains(keyword))) {
      return Icons.videocam_outlined;
    }
    if (_routerVendorKeywords.any((keyword) => vendor.contains(keyword))) {
      return Icons.router;
    }
    if (_printerVendorKeywords.any((keyword) => vendor.contains(keyword))) {
      return Icons.print_outlined;
    }

    if (device.openPorts.contains(80) || device.openPorts.contains(443)) {
      return Icons.dns; // Represents a generic network device/server
    }

    return Icons.devices_other;
  }
}
