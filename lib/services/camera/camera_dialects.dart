import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../utils/ip_utils.dart';
import '../../utils/mac_text.dart';
import 'camera_http.dart';

/// Kameraya yazılacak adres.
@immutable
class NewAddress {
  const NewAddress({
    required this.ip,
    required this.prefixLength,
    required this.gateway,
  });

  final String ip;
  final int prefixLength;
  final String gateway;

  String get mask => IpUtils.prefixToMask(prefixLength);
}

/// Bir kamera dilinde adres okuma ve yazma.
///
/// Sıra hep aynıdır: [open] girişi yapar ve cihazın MAC'ini söyler, doğru
/// kamera olduğu anlaşılınca [write] yazar. Adres yazılırken bağlantı
/// kopabilir; bu yüzden [write] yanıt gelmemesini hata saymaz, kamera yeni
/// adreste aranarak doğrulanır.
abstract class CameraDialect {
  const CameraDialect(this.http);

  final CameraHttp http;

  /// Cihazın kendi söylediği MAC; söylemezse null.
  Future<String?> open();

  Future<void> write(NewAddress address);

  /// Kamera yeni adresinde bulunduktan sonra kalan iş.
  Future<void> finish(NewAddress address) async {}

  /// Yazma isteğini gönderir. Yanıt gelmeden bağlantı koptuysa null döner.
  @protected
  Future<CameraResponse?> sendWrite(
    String method,
    String path, {
    String? body,
    String contentType = 'application/xml; charset=utf-8',
  }) async {
    try {
      return await http.send(
        method,
        path,
        body: body,
        contentType: contentType,
      );
    } on TimeoutException {
      return null;
    } on SocketException {
      return null;
    } on HttpException {
      return null;
    }
  }

  @protected
  static Never fail(CameraResponse response, [String? detail]) =>
      throw CameraException(switch (response.status) {
        403 => CameraErrorKind.forbidden,
        404 || 405 || 501 => CameraErrorKind.unsupported,
        _ => CameraErrorKind.rejected,
      }, detail ?? 'HTTP ${response.status}');
}

String? _tag(String xml, String name) => RegExp(
  '<(?:[\\w-]+:)?$name(?:\\s[^>]*)?>([^<]*)</',
  caseSensitive: false,
).firstMatch(xml)?.group(1)?.trim();

/// Hikvision, HiLook, HiWatch: ISAPI.
class HikvisionDialect extends CameraDialect {
  const HikvisionDialect(super.http);

  static const _path = '/ISAPI/System/Network/interfaces/1/ipAddress';

  @override
  Future<String?> open() async {
    final response = await http.send('GET', '/ISAPI/System/deviceInfo');
    if (!response.isOk) CameraDialect.fail(response);
    if (!response.body.contains('<DeviceInfo')) {
      throw const CameraException(CameraErrorKind.unsupported);
    }
    return macFromText(_tag(response.body, 'macAddress') ?? '');
  }

  @override
  Future<void> write(NewAddress address) async {
    final current = await http.send('GET', _path);
    if (!current.isOk) CameraDialect.fail(current);
    final edited = editAddress(current.body, address);
    if (edited == null) {
      throw const CameraException(CameraErrorKind.unsupported);
    }
    final response = await sendWrite('PUT', _path, body: edited);
    if (response == null) return;
    final code = _tag(response.body, 'statusCode');
    if (code == '7') {
      await sendWrite('PUT', '/ISAPI/System/reboot');
    } else if (!response.isOk || (code != null && code != '1')) {
      CameraDialect.fail(
        response,
        _tag(response.body, 'subStatusCode') ??
            _tag(response.body, 'statusString'),
      );
    }
  }

  /// Kameranın kendi belgesinde yalnız adres alanlarını değiştirir; IPv6 ve
  /// DNS gibi bilmediğimiz alanlar olduğu gibi geri yazılır.
  @visibleForTesting
  static String? editAddress(String xml, NewAddress address) {
    String? put(String source, String tag, String value) {
      final pattern = RegExp('<$tag>[^<]*</$tag>|<$tag\\s*/>');
      return pattern.hasMatch(source)
          ? source.replaceFirst(pattern, '<$tag>$value</$tag>')
          : null;
    }

    final gatewayAt = xml.indexOf('<DefaultGateway>');
    final gatewayEnd = xml.indexOf('</DefaultGateway>');
    // Ağ geçidinin içinde de <ipAddress> var; kameranınki ondan öncedir.
    final head = gatewayAt < 0 ? xml : xml.substring(0, gatewayAt);
    final withIp = put(head, 'ipAddress', address.ip);
    final withMask = withIp == null
        ? null
        : put(withIp, 'subnetMask', address.mask);
    if (withMask == null) return null;
    final top = put(withMask, 'addressingType', 'static') ?? withMask;
    if (gatewayAt < 0 || gatewayEnd < gatewayAt) return top;
    final gateway = xml.substring(gatewayAt, gatewayEnd);
    return top +
        (put(gateway, 'ipAddress', address.gateway) ?? gateway) +
        xml.substring(gatewayEnd);
  }
}

/// Dahua ve onun ürettikleri: configManager.cgi.
class DahuaDialect extends CameraDialect {
  DahuaDialect(super.http);

  static const _path = '/cgi-bin/configManager.cgi';
  var _interface = 'eth0';

  @override
  Future<String?> open() async {
    final response = await http.send(
      'GET',
      '$_path?action=getConfig&name=Network',
    );
    if (!response.isOk) CameraDialect.fail(response);
    final values = parseTable(response.body);
    _interface = values['Network.DefaultInterface'] ?? 'eth0';
    if (!RegExp(r'^\w+$').hasMatch(_interface) ||
        !values.containsKey('Network.$_interface.IPAddress')) {
      throw const CameraException(CameraErrorKind.unsupported);
    }
    return macFromText(values['Network.$_interface.PhysicalAddress'] ?? '');
  }

  @override
  Future<void> write(NewAddress address) async {
    final prefix = 'Network.$_interface';
    final response = await sendWrite(
      'GET',
      '$_path?action=setConfig'
          '&$prefix.DhcpEnable=false'
          '&$prefix.IPAddress=${address.ip}'
          '&$prefix.SubnetMask=${address.mask}'
          '&$prefix.DefaultGateway=${address.gateway}',
    );
    if (response == null) return;
    if (!response.isOk || !response.body.trim().startsWith('OK')) {
      CameraDialect.fail(response, response.body.trim().split('\n').first);
    }
  }

  /// `table.Network.eth0.IPAddress=192.168.1.108` satırları.
  @visibleForTesting
  static Map<String, String> parseTable(String body) => {
    for (final line in const LineSplitter().convert(body))
      if (line.indexOf('=') case final at when at > 0)
        line.substring(0, at).trim().replaceFirst('table.', ''): line
            .substring(at + 1)
            .trim(),
  };
}

/// Markası bilinmeyen kamera: ONVIF Device Management.
class OnvifDialect extends CameraDialect {
  OnvifDialect(super.http, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  var _offset = Duration.zero;
  String? _token;

  @override
  Future<String?> open() async {
    // Şifre özeti kameranın saatine bağlıdır; saati yanlış kamera doğru
    // şifreyi de reddeder. Saat girişsiz sorulabilir.
    final time = await _call('<tds:GetSystemDateAndTime/>', login: false);
    final cameraTime = parseTime(time.body);
    if (cameraTime != null) _offset = cameraTime.difference(_clock().toUtc());

    final response = await _call('<tds:GetNetworkInterfaces/>');
    final match = RegExp(
      r'<(?:[\w-]+:)?NetworkInterfaces\s[^>]*token="([^"]+)"',
    ).firstMatch(response.body);
    if (match == null) {
      throw const CameraException(CameraErrorKind.unsupported);
    }
    _token = match.group(1);
    return macFromText(_tag(response.body, 'HwAddress') ?? '');
  }

  @override
  Future<void> write(NewAddress address) async {
    final body =
        '<tds:SetNetworkInterfaces>'
        '<tds:InterfaceToken>$_token</tds:InterfaceToken>'
        '<tds:NetworkInterface><tt:Enabled>true</tt:Enabled><tt:IPv4>'
        '<tt:Enabled>true</tt:Enabled><tt:Manual>'
        '<tt:Address>${address.ip}</tt:Address>'
        '<tt:PrefixLength>${address.prefixLength}</tt:PrefixLength>'
        '</tt:Manual><tt:DHCP>false</tt:DHCP></tt:IPv4>'
        '</tds:NetworkInterface></tds:SetNetworkInterfaces>';
    final response = await _write(body);
    if (response == null) return;
    if (_tag(response.body, 'RebootNeeded')?.toLowerCase() == 'true') {
      await _write('<tds:SystemReboot/>');
    }
  }

  /// Ağ geçidi adresle birlikte yazılamaz; kamera eski ağındayken yeni ağın
  /// geçidini de kabul etmez.
  @override
  Future<void> finish(NewAddress address) async {
    await _call(
      '<tds:SetNetworkDefaultGateway>'
      '<tds:IPv4Address>${address.gateway}</tds:IPv4Address>'
      '</tds:SetNetworkDefaultGateway>',
    );
  }

  Future<CameraResponse?> _write(String body) async {
    final response = await sendWrite(
      'POST',
      '/onvif/device_service',
      body: _envelope(body, login: true),
      contentType: 'application/soap+xml; charset=utf-8',
    );
    if (response != null) _check(response);
    return response;
  }

  Future<CameraResponse> _call(String body, {bool login = true}) async {
    final response = await http.send(
      'POST',
      '/onvif/device_service',
      body: _envelope(body, login: login),
      contentType: 'application/soap+xml; charset=utf-8',
      login: login,
    );
    if (login) _check(response);
    return response;
  }

  static void _check(CameraResponse response) {
    final body = response.body;
    if (body.contains('NotAuthorized') ||
        body.contains('FailedAuthentication')) {
      throw const CameraException(CameraErrorKind.wrongPassword);
    }
    if (!response.isOk) {
      CameraDialect.fail(response, _tag(body, 'Text'));
    }
  }

  String _envelope(String body, {required bool login}) =>
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope" '
      'xmlns:tds="http://www.onvif.org/ver10/device/wsdl" '
      'xmlns:tt="http://www.onvif.org/ver10/schema">'
      '<s:Header>${login ? _security() : ''}</s:Header>'
      '<s:Body>$body</s:Body></s:Envelope>';

  String _security() {
    final random = Random.secure();
    final nonce = [for (var i = 0; i < 16; i++) random.nextInt(256)];
    final now = _clock().toUtc().add(_offset);
    final created = '${now.toIso8601String().split('.').first}Z';
    const oasis = 'http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-';
    return '<wsse:Security s:mustUnderstand="1" '
        'xmlns:wsse="${oasis}wssecurity-secext-1.0.xsd" '
        'xmlns:wsu="${oasis}wssecurity-utility-1.0.xsd">'
        '<wsse:UsernameToken>'
        '<wsse:Username>${const HtmlEscape().convert(http.user)}'
        '</wsse:Username>'
        '<wsse:Password Type="${oasis}username-token-profile-1.0'
        '#PasswordDigest">'
        '${passwordDigest(nonce, created, http.password)}</wsse:Password>'
        '<wsse:Nonce EncodingType="${oasis}soap-message-security-1.0'
        '#Base64Binary">${base64Encode(nonce)}</wsse:Nonce>'
        '<wsu:Created>$created</wsu:Created>'
        '</wsse:UsernameToken></wsse:Security>';
  }

  @visibleForTesting
  static String passwordDigest(
    List<int> nonce,
    String created,
    String password,
  ) => base64Encode(
    sha1.convert([
      ...nonce,
      ...utf8.encode(created),
      ...utf8.encode(password),
    ]).bytes,
  );

  @visibleForTesting
  static DateTime? parseTime(String xml) {
    final utc = RegExp(
      r'<(?:[\w-]+:)?UTCDateTime>([\s\S]*?)</(?:[\w-]+:)?UTCDateTime>',
    ).firstMatch(xml)?.group(1);
    if (utc == null) return null;
    int? at(String name) => int.tryParse(_tag(utc, name) ?? '');
    if ((at('Year'), at('Month'), at('Day'), at('Hour'), at('Minute')) case (
      final int year,
      final int month,
      final int day,
      final int hour,
      final int minute,
    )) {
      return DateTime.utc(year, month, day, hour, minute, at('Second') ?? 0);
    }
    return null;
  }
}
