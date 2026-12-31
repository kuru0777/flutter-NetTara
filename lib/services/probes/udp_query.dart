import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Her adrese aynı UDP sorusunu gönderir, [parse] ile okunabilen
/// yanıtları adrese göre toplar. Sorulmayan adresten gelen paket sayılmaz.
Future<Map<String, T>> askEach<T extends Object>(
  Iterable<String> ips, {
  required int port,
  required Uint8List query,
  required T? Function(Uint8List data) parse,
  required Duration timeout,
  bool Function()? isCancelled,
}) async {
  final answers = <String, T>{};
  final targets = [for (final ip in ips) ?InternetAddress.tryParse(ip)];
  if (targets.isEmpty) return answers;
  final asked = {for (final t in targets) t.address};

  RawDatagramSocket? socket;
  StreamSubscription<RawSocketEvent>? subscription;
  try {
    final open = socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      0,
    );
    subscription = open.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = open.receive();
      if (datagram == null || !asked.contains(datagram.address.address)) {
        return;
      }
      final answer = parse(datagram.data);
      if (answer != null) answers[datagram.address.address] = answer;
    }, onError: (Object _) {});

    void ask() {
      for (final target in targets) {
        if (answers.containsKey(target.address)) continue;
        try {
          open.send(query, target, port);
        } on SocketException {
          // Bu adrese yol yok; diğerleri sorulmaya devam eder.
        }
      }
    }

    ask();
    // İlk paket adres çözülürken düşebilir; yanıtsızlara bir kez daha sorulur.
    var repeated = false;
    final watch = Stopwatch()..start();
    while (watch.elapsed < timeout && answers.length < targets.length) {
      if (isCancelled?.call() ?? false) break;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!repeated && watch.elapsed > timeout ~/ 3) {
        repeated = true;
        ask();
      }
    }
  } catch (e) {
    debugPrint('UDP $port sorulamadı: $e');
  } finally {
    await subscription?.cancel();
    socket?.close();
  }
  return answers;
}
