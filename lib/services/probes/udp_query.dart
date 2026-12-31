import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Aynı anda açık tutulan soket sayısı.
const _concurrency = 64;

/// Her adrese aynı UDP sorusunu gönderir, [parse] ile okunabilen yanıtları
/// adrese göre toplar.
///
/// Her adresin soketi ayrıdır. Windows, kapalı porta giden paketin reddini
/// sokete hata olarak yazar ve soket kapanır; ortak sokette tek bir kapalı
/// cihaz bütün ağın yanıtını kaybettiriyordu.
Future<Map<String, T>> askEach<T extends Object>(
  Iterable<String> ips, {
  required int port,
  required Uint8List query,
  required T? Function(Uint8List data) parse,
  required Duration timeout,
  bool Function()? isCancelled,
}) async {
  final answers = <String, T>{};
  final queue = [for (final ip in ips) ?InternetAddress.tryParse(ip)];

  Future<void> worker() async {
    while (queue.isNotEmpty && !(isCancelled?.call() ?? false)) {
      final target = queue.removeLast();
      final answer = await _ask(target, port, query, parse, timeout);
      if (answer != null) answers[target.address] = answer;
    }
  }

  await Future.wait([
    for (var i = 0; i < _concurrency && i < queue.length; i++) worker(),
  ]);
  return answers;
}

Future<T?> _ask<T extends Object>(
  InternetAddress target,
  int port,
  Uint8List query,
  T? Function(Uint8List data) parse,
  Duration timeout,
) async {
  RawDatagramSocket? socket;
  Timer? repeat;
  try {
    final open = socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      0,
    );
    final result = Completer<T?>();
    void finish(T? value) {
      if (!result.isCompleted) result.complete(value);
    }

    open.listen(
      (event) {
        if (event != RawSocketEvent.read) return;
        final datagram = open.receive();
        if (datagram == null || datagram.address != target) return;
        final answer = parse(datagram.data);
        if (answer != null) finish(answer);
      },
      // Port kapalı; beklemenin anlamı yok.
      onError: (Object _) => finish(null),
      onDone: () => finish(null),
    );

    open.send(query, target, port);
    // İlk paket adres çözülürken düşebilir; bir kez daha sorulur.
    repeat = Timer(timeout ~/ 3, () {
      if (!result.isCompleted) open.send(query, target, port);
    });
    return await result.future.timeout(timeout, onTimeout: () => null);
  } catch (e) {
    // Adrese yol yok ya da soket açılamadı; diğerleri sorulmaya devam eder.
    debugPrint('UDP $port sorulamadı (${target.address}): $e');
    return null;
  } finally {
    repeat?.cancel();
    socket?.close();
  }
}
