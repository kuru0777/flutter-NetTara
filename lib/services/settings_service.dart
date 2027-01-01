import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'platform_capabilities.dart';

/// Kullanıcı ayarlarının kalıcı deposu.
class SettingsService {
  SettingsService({
    SharedPreferences? preferences,
    PlatformCapabilities? capabilities,
  }) : _injected = preferences,
       _capabilities = capabilities ?? PlatformCapabilities.detect();

  /// Varsayılan değerler platforma göre değişir: mobilde daha düşük
  /// eşzamanlılık, daha uzun zaman aşımı.
  final PlatformCapabilities _capabilities;

  PlatformCapabilities get capabilities => _capabilities;

  static const String _themeKey = 'theme_mode';
  static const String _probeTimeoutKey = 'probe_timeout';
  static const String _portTimeoutKey = 'port_timeout';
  static const String _concurrencyKey = 'scan_concurrency';
  static const String _customRangesKey = 'custom_ranges';
  static const String _customPortsKey = 'custom_ports';
  static const String _selectedInterfaceKey = 'selected_interface';
  static const String _resolveHostnamesKey = 'resolve_hostnames';
  static const String _maxScansKey = 'max_scans';
  static const String _scanCommonSubnetsKey = 'scan_common_subnets';
  static const String _identifyDevicesKey = 'identify_devices';
  static const String _discoverOnvifKey = 'discover_onvif';
  static const String _discoverMdnsKey = 'discover_mdns';
  static const String _discoverLldpKey = 'discover_lldp';
  static const String _querySnmpKey = 'query_snmp';
  static const String _snmpCommunityKey = 'snmp_community';
  static const String _completedStepsKey = 'completed_guide_steps';
  static const String _languageKey = 'language';
  static const String _watchMinutesKey = 'watch_minutes';
  static const String _technicianKey = 'report_technician';
  static const String _removedCamerasKey = 'removed_cameras';

  // Keşif zaman aşımı sınırları (ms).
  static const int minProbeTimeout = 200;
  static const int maxProbeTimeout = 3000;

  // Port taraması zaman aşımı sınırları (ms).
  //
  // Eski sürümde tek bir "ping timeout" değeri hem keşif hem port taraması
  // için kullanılıyordu; oysa keşif hızlı, port taraması toleranslı olmalı.
  static const int minPortTimeout = 300;
  static const int maxPortTimeout = 5000;

  static const int minConcurrency = 16;
  static const int maxConcurrency = 512;

  static const int defaultMaxScans = 200;

  final SharedPreferences? _injected;
  late final SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = _injected ?? await SharedPreferences.getInstance();
  }

  // --- Tema ---------------------------------------------------------------

  /// Uygulama koyu temada tasarlandı; seçim yapılmadıysa onunla açılır.
  ThemeMode getThemeMode() {
    final themeString = _prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (e) => e.toString() == themeString,
      orElse: () => ThemeMode.dark,
    );
  }

  Future<void> setThemeMode(ThemeMode theme) =>
      _prefs.setString(_themeKey, theme.toString());

  // --- Dil ----------------------------------------------------------------

  /// Seçilen dilin kodu (`tr`, `en`). Null ise sistem dili kullanılır.
  String? getLanguage() => _prefs.getString(_languageKey);

  Future<void> setLanguage(String? code) async {
    if (code == null) {
      await _prefs.remove(_languageKey);
    } else {
      await _prefs.setString(_languageKey, code);
    }
  }

  // --- Düzenli tarama -----------------------------------------------------

  /// Uygulama açıkken kaç dakikada bir yeniden taranacağı. 0 = kapalı.
  int getWatchMinutes() => _prefs.getInt(_watchMinutesKey) ?? 0;

  Future<void> setWatchMinutes(int minutes) =>
      _prefs.setInt(_watchMinutesKey, minutes < 0 ? 0 : minutes);

  // --- Rapor --------------------------------------------------------------

  /// Raporda "Hazırlayan" satırına yazılan ad.
  String getTechnician() => _prefs.getString(_technicianKey) ?? '';

  Future<void> setTechnician(String name) =>
      _prefs.setString(_technicianKey, name.trim());

  // --- Zaman aşımları -----------------------------------------------------

  int getProbeTimeout() {
    final value = _prefs.getInt(_probeTimeoutKey);
    // Eski sürümdeki tek anahtar ('ping_timeout') varsa devral.
    final legacy = _prefs.getInt('ping_timeout');
    return _clamp(
      value ?? legacy ?? _capabilities.defaultProbeTimeout.inMilliseconds,
      minProbeTimeout,
      maxProbeTimeout,
    );
  }

  Future<void> setProbeTimeout(int milliseconds) => _prefs.setInt(
    _probeTimeoutKey,
    _clamp(milliseconds, minProbeTimeout, maxProbeTimeout),
  );

  int getPortTimeout() => _clamp(
    _prefs.getInt(_portTimeoutKey) ??
        _capabilities.defaultPortTimeout.inMilliseconds,
    minPortTimeout,
    maxPortTimeout,
  );

  Future<void> setPortTimeout(int milliseconds) => _prefs.setInt(
    _portTimeoutKey,
    _clamp(milliseconds, minPortTimeout, maxPortTimeout),
  );

  int getConcurrency() => _clamp(
    _prefs.getInt(_concurrencyKey) ?? _capabilities.defaultConcurrency,
    minConcurrency,
    maxConcurrency,
  );

  Future<void> setConcurrency(int value) => _prefs.setInt(
    _concurrencyKey,
    _clamp(value, minConcurrency, maxConcurrency),
  );

  // --- Özel tarama aralıkları ---------------------------------------------

  /// Kullanıcının elle girdiği CIDR aralıkları (`192.168.50.0/24` gibi).
  ///
  /// Boşsa otomatik tespit edilen yerel ağ kullanılır.
  List<String> getCustomRanges() =>
      _prefs.getStringList(_customRangesKey) ?? const [];

  Future<void> setCustomRanges(List<String> ranges) =>
      _prefs.setStringList(_customRangesKey, ranges);

  /// Kullanıcının tanımladığı port listesi. Boşsa varsayılan liste kullanılır.
  List<int> getCustomPorts() {
    final raw = _prefs.getStringList(_customPortsKey);
    if (raw == null) return const [];
    return raw
        .map(int.tryParse)
        .whereType<int>()
        .where((p) => p > 0 && p <= 65535)
        .toList();
  }

  Future<void> setCustomPorts(List<int> ports) => _prefs.setStringList(
    _customPortsKey,
    ports.map((p) => p.toString()).toList(),
  );

  // --- Ağ arayüzü ---------------------------------------------------------

  /// Kullanıcının sabitlediği ağ arayüzünün adı. Null ise otomatik seçilir.
  String? getSelectedInterface() => _prefs.getString(_selectedInterfaceKey);

  Future<void> setSelectedInterface(String? name) async {
    if (name == null) {
      await _prefs.remove(_selectedInterfaceKey);
    } else {
      await _prefs.setString(_selectedInterfaceKey, name);
    }
  }

  // --- Diğer --------------------------------------------------------------

  bool getResolveHostnames() =>
      _prefs.getBool(_resolveHostnamesKey) ??
      _capabilities.resolvesHostnamesByDefault;

  /// Gelişmiş/ekstrem modda yaygın subnet listesi de taransın mı.
  ///
  /// Mobilde varsayılan olarak kapalıdır: 12 ek subnet 3000'den fazla
  /// adres demektir ve pili hızla tüketir.
  bool getScanCommonSubnets() =>
      _prefs.getBool(_scanCommonSubnetsKey) ??
      _capabilities.scansCommonSubnetsByDefault;

  Future<void> setScanCommonSubnets(bool value) =>
      _prefs.setBool(_scanCommonSubnetsKey, value);

  Future<void> setResolveHostnames(bool value) =>
      _prefs.setBool(_resolveHostnamesKey, value);

  // --- Cihaz tanımlama ----------------------------------------------------

  /// Cihaz türü tespiti (banner toplama + sınıflandırma) açık mı.
  bool getIdentifyDevices() => _prefs.getBool(_identifyDevicesKey) ?? true;

  Future<void> setIdentifyDevices(bool value) =>
      _prefs.setBool(_identifyDevicesKey, value);

  /// ONVIF keşfi açık mı. Kameraları model adıyla bulan en güçlü sinyaldir.
  bool getDiscoverOnvif() => _prefs.getBool(_discoverOnvifKey) ?? true;

  Future<void> setDiscoverOnvif(bool value) =>
      _prefs.setBool(_discoverOnvifKey, value);

  /// mDNS (Bonjour) keşfi açık mı. Yazıcı ve medya cihazlarını (AirPlay/
  /// Chromecast) kendi ilanlarından bulur; ONVIF gibi pasif, varsayılan açık.
  bool getDiscoverMdns() => _prefs.getBool(_discoverMdnsKey) ?? true;

  Future<void> setDiscoverMdns(bool value) =>
      _prefs.setBool(_discoverMdnsKey, value);

  /// LLDP/CDP ile L2 komşu (switch/router/AP) keşfi açık mı.
  ///
  /// **Varsayılan kapalıdır.** Pasif dinleme ~45 sn sürer ve ham paket
  /// yakalama sürücüsü (Windows'ta Npcap) gerektirir; kullanıcı bilinçli
  /// açmalıdır.
  bool getDiscoverLldp() => _prefs.getBool(_discoverLldpKey) ?? false;

  Future<void> setDiscoverLldp(bool value) =>
      _prefs.setBool(_discoverLldpKey, value);

  /// SNMP sorgusu açık mı.
  ///
  /// **Varsayılan kapalıdır.** `public` community string'iyle sorgu
  /// göndermek kurumsal ağlarda yetkisiz erişim denemesi olarak
  /// kaydedilebilir; kullanıcı uyarıyı okuyup bilinçli olarak açmalıdır.
  bool getQuerySnmp() => _prefs.getBool(_querySnmpKey) ?? false;

  Future<void> setQuerySnmp(bool value) => _prefs.setBool(_querySnmpKey, value);

  String getSnmpCommunity() => _prefs.getString(_snmpCommunityKey) ?? 'public';

  Future<void> setSnmpCommunity(String value) => _prefs.setString(
    _snmpCommunityKey,
    value.trim().isEmpty ? 'public' : value.trim(),
  );

  int getMaxScans() => _prefs.getInt(_maxScansKey) ?? defaultMaxScans;

  Future<void> setMaxScans(int value) =>
      _prefs.setInt(_maxScansKey, value.clamp(10, 5000));

  // --- Kaldırılan kameralar -----------------------------------------------

  /// Kullanıcının "artık yok" dediği kameralar: kimlik ve o kaydın son
  /// görülme zamanı.
  Map<String, DateTime> getRemovedCameras() => {
    for (final line in _prefs.getStringList(_removedCamerasKey) ?? const [])
      if (line.split('|') case [final key, final date])
        key: ?DateTime.tryParse(date),
  };

  /// [lastSeen] null ise kayıt silinir, kamera yeniden kayıp sayılır.
  Future<void> setCameraRemoved(String key, DateTime? lastSeen) async {
    final next = {...getRemovedCameras()}..remove(key);
    if (lastSeen != null) next[key] = lastSeen;
    await _prefs.setStringList(_removedCamerasKey, [
      for (final MapEntry(:key, value: date) in next.entries)
        '$key|${date.toIso8601String()}',
    ]);
  }

  // --- Kılavuz ilerlemesi -------------------------------------------------

  /// Kullanıcının tamamladığını işaretlediği kılavuz adımlarının kimlikleri.
  ///
  /// Kalıcı saklanır: bir kurulum birden çok ziyarete yayılabilir, teknisyen
  /// nerede kaldığını sonraki gün de görebilmeli.
  Set<String> getCompletedSteps() =>
      _prefs.getStringList(_completedStepsKey)?.toSet() ?? const {};

  Future<void> setStepCompleted(String stepId, bool completed) async {
    final current = getCompletedSteps().toSet();
    if (completed) {
      current.add(stepId);
    } else {
      current.remove(stepId);
    }
    await _prefs.setStringList(_completedStepsKey, current.toList());
  }

  /// Bir kılavuzun tüm adımlarının işaretini kaldırır (sıfırdan başlamak için).
  Future<void> clearCompletedSteps(Iterable<String> stepIds) async {
    final current = getCompletedSteps().toSet()..removeAll(stepIds);
    await _prefs.setStringList(_completedStepsKey, current.toList());
  }

  static int _clamp(int value, int min, int max) =>
      value < min ? min : (value > max ? max : value);
}
