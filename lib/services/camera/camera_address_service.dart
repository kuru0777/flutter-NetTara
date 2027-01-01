import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../models/device_model.dart';
import '../../utils/ip_utils.dart';
import '../../utils/mac_text.dart';
import '../network_interface_service.dart';
import '../ping_probe.dart';
import 'camera_dialects.dart';
import 'camera_http.dart';
import 'temporary_address.dart';

/// Kameranın hangi dili konuştuğu.
enum CameraLanguage {
  hikvision,
  dahua,
  onvif;

  /// Üretici ve model adından. Marka dili bilinmiyorsa yalnız ONVIF.
  static List<CameraLanguage> of(Device device) {
    final text = '${device.vendor} ${device.classification.model ?? ''}'
        .toLowerCase();
    bool has(List<String> words) => words.any(text.contains);
    if (has(const ['hikvision', 'hilook', 'hiwatch', 'ds-2'])) {
      return const [hikvision, onvif];
    }
    if (has(const ['dahua', 'amcrest', 'lorex', 'ipc-h', 'dh-'])) {
      return const [dahua, onvif];
    }
    return const [onvif];
  }
}

enum AddressChangeStep {
  /// Yeni adresin boş olduğu sınanıyor.
  checking,

  /// Bilgisayara geçici adres veriliyor (Windows izin sorar).
  borrowing,

  /// Kameraya giriş yapılıyor.
  signingIn,

  /// Yeni adres yazılıyor.
  writing,

  /// Kamera yeni adresinde aranıyor.
  finding,
}

@immutable
class AddressChangeRequest {
  const AddressChangeRequest({
    required this.device,
    required this.address,
    required this.user,
    required this.password,
  });

  final Device device;
  final NewAddress address;
  final String user;
  final String password;
}

/// Kameranın IP adresini değiştirir.
class CameraAddressService {
  const CameraAddressService({
    this._interfaces,
    this._temporary = const TemporaryAddress(),
    this._ping = const PingProbe(),
    this._ports = const [80, 443, 8000, 8080, 8899, 2020],
    this._occupancyPorts = const [80, 443, 554, 445],
    this._findTimeout = const Duration(seconds: 100),
  });

  final Future<List<LocalNetworkInterface>> Function()? _interfaces;
  final TemporaryAddress _temporary;
  final PingProbe _ping;
  final List<int> _ports;

  /// Yeni adreste başka biri var mı diye bakılan portlar.
  final List<int> _occupancyPorts;

  /// Yeniden başlayan kameranın açılması bir dakikayı bulur.
  final Duration _findTimeout;

  bool get canBorrowAddress => _temporary.isSupported;

  /// Kameraya bu cihazdan ulaşma yolu.
  Future<CameraRoute> routeTo(Device device) async {
    final list = _interfaces ?? NetworkInterfaceService().listInterfaces;
    final interfaces = await list();
    for (final i in interfaces) {
      if (i.range?.contains(device.ip) ?? false) {
        return CameraRoute.direct(InternetAddress(i.address));
      }
    }
    // Yönlendirilen ağdaki kamera taramada yanıt vermiştir.
    if (device.responseTimeMs != null || device.openPorts.isNotEmpty) {
      return const CameraRoute.direct(null);
    }
    return interfaces.isNotEmpty && _temporary.isSupported
        ? CameraRoute.borrow(interfaces.first.address)
        : const CameraRoute.none();
  }

  /// Adresi yazar ve kamerayı yeni adresinde arar.
  ///
  /// Yazıldı ama bulunamadıysa false döner; kamera hâlâ açılıyor ya da başka
  /// bir ağda olabilir. Yazılamadıysa [CameraException] fırlatır.
  /// [helperAddress], geçici adres gerektiğinde bilgisayara verilecek olandır.
  Future<bool> change(
    AddressChangeRequest request, {
    String? helperAddress,
    void Function(AddressChangeStep step)? onStep,
  }) async {
    final target = request.address;
    onStep?.call(AddressChangeStep.checking);
    final route = await routeTo(request.device);
    if (route.kind == CameraRouteKind.none) {
      throw const CameraException(CameraErrorKind.needsComputer);
    }
    if (await _isTaken(target.ip)) {
      throw const CameraException(CameraErrorKind.addressTaken);
    }

    var source = route.source;
    Future<void> Function()? release;
    final CameraDialect dialect;
    final int port;
    try {
      if (route.kind == CameraRouteKind.borrow) {
        if (helperAddress == null) {
          throw const CameraException(CameraErrorKind.temporaryAddressFailed);
        }
        onStep?.call(AddressChangeStep.borrowing);
        release = await _temporary.acquire(
          localIp: route.localIp!,
          address: helperAddress,
          prefixLength: 24,
        );
        source = InternetAddress(helperAddress);
      }
      onStep?.call(AddressChangeStep.signingIn);
      dialect = await _signIn(request, source);
      port = dialect.http.port;
      try {
        onStep?.call(AddressChangeStep.writing);
        await dialect.write(target);
      } finally {
        dialect.http.close();
      }
    } on TimeoutException {
      throw const CameraException(CameraErrorKind.unreachable);
    } on SocketException catch (e) {
      throw CameraException(CameraErrorKind.unreachable, e.message);
    } on HttpException catch (e) {
      throw CameraException(CameraErrorKind.unreachable, e.message);
    } finally {
      await release?.call();
    }

    onStep?.call(AddressChangeStep.finding);
    final watch = Stopwatch()..start();
    while (watch.elapsed < _findTimeout) {
      if (await _connects(target.ip, port, null)) {
        await _finish(dialect, request, port);
        return true;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    return false;
  }

  /// Girişi yapılmış ve doğru kamera olduğu anlaşılmış bağlantı.
  Future<CameraDialect> _signIn(
    AddressChangeRequest request,
    InternetAddress? source,
  ) async {
    final device = request.device;
    final open = <int>[];
    await Future.wait([
      for (final port in {
        ...device.openPorts.where(_ports.contains),
        ..._ports,
      })
        () async {
          if (await _connects(device.ip, port, source)) open.add(port);
        }(),
    ]);
    if (open.isEmpty) {
      throw const CameraException(CameraErrorKind.unreachable);
    }
    open.sort((a, b) => _ports.indexOf(a).compareTo(_ports.indexOf(b)));

    for (final language in CameraLanguage.of(device)) {
      for (final port in open) {
        final http = CameraHttp(
          host: device.ip,
          port: port,
          user: request.user,
          password: request.password,
          sourceAddress: source,
        );
        final dialect = _dialect(language, http);
        try {
          final mac = await dialect.open();
          // Adres o arada başka bir cihaza geçmiş ya da iki cihaz aynı
          // adreste olabilir; yanlış kameranın ayarı yazılmasın.
          if (mac != null &&
              device.mac.isNotEmpty &&
              !sameMac(mac, device.mac)) {
            throw const CameraException(CameraErrorKind.otherDevice);
          }
          return dialect;
        } on CameraException catch (e) {
          http.close();
          // Yanlış şifre başka dilde bir daha denenmez: kamera kilitlenir.
          if (e.kind != CameraErrorKind.unsupported) rethrow;
        } on TimeoutException {
          http.close();
        } on SocketException {
          http.close();
        } on HttpException {
          http.close();
        }
      }
    }
    throw const CameraException(CameraErrorKind.unsupported);
  }

  static CameraDialect _dialect(CameraLanguage language, CameraHttp http) =>
      switch (language) {
        CameraLanguage.hikvision => HikvisionDialect(http),
        CameraLanguage.dahua => DahuaDialect(http),
        CameraLanguage.onvif => OnvifDialect(http),
      };

  /// Ağ geçidi yazılamazsa da kamera yerindedir; iş başarısız sayılmaz.
  static Future<void> _finish(
    CameraDialect old,
    AddressChangeRequest request,
    int port,
  ) async {
    if (old is! OnvifDialect) return;
    final http = CameraHttp(
      host: request.address.ip,
      port: port,
      user: request.user,
      password: request.password,
    );
    try {
      final dialect = OnvifDialect(http);
      await dialect.open();
      await dialect.finish(request.address);
    } catch (e) {
      debugPrint('Ağ geçidi yazılamadı: $e');
    } finally {
      http.close();
    }
  }

  Future<bool> _isTaken(String ip) async {
    final answers = await Future.wait([
      _ping.ping([ip]).then((found) => found.isNotEmpty),
      for (final port in _occupancyPorts) _connects(ip, port, null),
    ]);
    return answers.any((a) => a);
  }

  static Future<bool> _connects(
    String ip,
    int port,
    InternetAddress? source,
  ) async {
    try {
      final socket = await Socket.connect(
        ip,
        port,
        sourceAddress: source,
        timeout: const Duration(seconds: 2),
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Girilen adresin sorunu; sorun yoksa null.
  static NewAddressProblem? problemOf(
    NewAddress address, {
    required Device device,
    required Iterable<Device> others,
  }) {
    final range = IpUtils.tryParseCidr('${address.ip}/${address.prefixLength}');
    if (range == null || !IpUtils.isPrivate(address.ip)) {
      return NewAddressProblem.invalid;
    }
    if (!range.contains(address.ip)) return NewAddressProblem.invalid;
    if (!range.contains(address.gateway) || address.gateway == address.ip) {
      return NewAddressProblem.gateway;
    }
    if (address.ip == device.ip) return NewAddressProblem.same;
    return others.any((d) => d.ip == address.ip)
        ? NewAddressProblem.taken
        : null;
  }
}

enum NewAddressProblem { invalid, gateway, same, taken }

enum CameraRouteKind { direct, borrow, none }

@immutable
class CameraRoute {
  const CameraRoute.direct(this.source)
    : kind = CameraRouteKind.direct,
      localIp = null;

  /// [localIp] adresli karta kameranın aralığından geçici bir adres verilir.
  const CameraRoute.borrow(this.localIp)
    : kind = CameraRouteKind.borrow,
      source = null;

  const CameraRoute.none()
    : kind = CameraRouteKind.none,
      source = null,
      localIp = null;

  final CameraRouteKind kind;
  final InternetAddress? source;
  final String? localIp;
}
