import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('nettara/multicast');

/// [action] sürerken Android'in çok noktaya yayın süzgecini açar.
///
/// Telefonlar pil için kendilerine doğrudan gelmeyen Wi-Fi paketlerini
/// düşürür. Yanlış ağdaki kamera telefona doğrudan yanıt veremez, yanıtını
/// bütün ağa yayınlar; süzgeç kapalıyken o yanıt hiç görünmez.
Future<T> withMulticastLock<T>(Future<T> Function() action) async {
  if (!Platform.isAndroid) return action();
  await _call('acquire');
  try {
    return await action();
  } finally {
    await _call('release');
  }
}

Future<void> _call(String method) async {
  try {
    await _channel.invokeMethod<void>(method);
  } catch (e) {
    // Kilit alınamazsa yalnız yayınlanan yanıtlar kaçar.
    debugPrint('Çok noktaya yayın kilidi ($method): $e');
  }
}
