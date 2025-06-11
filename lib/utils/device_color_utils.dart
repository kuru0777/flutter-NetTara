import 'package:flutter/material.dart';

class DeviceColorUtils {
  static const List<Color> _deviceColors = [
    Color(0xFF3B82F6), // Blue
    Color(0xFF10B981), // Emerald
    Color(0xFF8B5CF6), // Purple
    Color(0xFFF59E0B), // Amber
    Color(0xFFEF4444), // Red
    Color(0xFF06B6D4), // Cyan
    Color(0xFF84CC16), // Lime
    Color(0xFFEC4899), // Pink
  ];

  /// Vendor adına göre tutarlı bir renk döndürür
  static Color getDeviceColor(String vendor) {
    final vendorHash = vendor.hashCode;
    return _deviceColors[vendorHash.abs() % _deviceColors.length];
  }

  /// Renk paletindeki tüm renkleri döndürür
  static List<Color> get allColors => List.unmodifiable(_deviceColors);

  /// Belirli bir indeksteki rengi döndürür
  static Color getColorByIndex(int index) {
    return _deviceColors[index % _deviceColors.length];
  }
}
