import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/ip_history_model.dart';
import 'package:nettara/models/l2_neighbor.dart';
import 'package:nettara/models/scan_history_model.dart';
import 'package:nettara/models/scan_progress.dart';
import 'package:nettara/services/network_interface_service.dart';

/// Testlerin ve README görüntülerinin ortak, uydurma ağı.
///
/// Gerçek bir yere ait hiçbir şey içermez: MAC adresleri belgeler için
/// ayrılmış `00:00:5E:00:53:xx` aralığındandır (RFC 7042).
const demoInterface = LocalNetworkInterface(
  name: 'Ethernet',
  address: '192.168.50.20',
  prefixLength: 24,
  isVirtual: false,
);

final demoDate = DateTime(2026, 8, 14, 10, 30);

String _mac(int n) =>
    '00:00:5E:00:53:${n.toRadixString(16).padLeft(2, '0').toUpperCase()}';

Device demoDevice(
  int octet, {
  DeviceClass type = DeviceClass.unknown,
  String vendor = kUnknownVendor,
  String? model,
  String? label,
  String? hostname,
  List<int> ports = const [],
  bool online = true,
  int score = 100,
  String prefix = '192.168.50.',
  bool withMac = true,
}) => Device(
  ip: '$prefix$octet',
  mac: withMac ? _mac(octet) : '',
  vendor: vendor,
  arpType: ArpEntryType.dynamic,
  openPorts: ports,
  hostname: hostname,
  label: label,
  isOnline: online,
  responseTimeMs: online ? 2 + octet % 9 : null,
  firstSeen: DateTime(2026, 6, 2, 9, 15),
  lastSeen: demoDate,
  classification: type == DeviceClass.unknown
      ? DeviceClassification.unknown
      : DeviceClassification(
          deviceClass: type,
          score: score,
          model: model,
          evidence: [
            if (type == DeviceClass.ipCamera) ...[
              const ClassificationEvidence(
                reason: "Cihaz ONVIF keşfine 'kamera' olarak yanıt verdi",
                reasonEn: "Answered ONVIF discovery as a 'camera'",
                score: 100,
              ),
              const ClassificationEvidence(
                reason: 'RTSP görüntü portu (554) açık',
                reasonEn: 'RTSP video port (554) is open',
                score: 40,
              ),
            ] else
              const ClassificationEvidence(
                reason: 'Üretici adı bu türle eşleşiyor',
                reasonEn: 'The vendor name matches this type',
                score: 40,
              ),
          ],
        ),
);

const _hik = 'Hangzhou Hikvision Digital Technology Co.,Ltd.';
const _dahua = 'Zhejiang Dahua Technology Co., Ltd.';

final demoDevices = <Device>[
  demoDevice(
    1,
    type: DeviceClass.router,
    vendor: 'Routerboard.com',
    hostname: 'merkez-router',
    ports: [22, 53, 80, 443],
  ),
  demoDevice(
    2,
    type: DeviceClass.managedSwitch,
    vendor: 'TP-LINK TECHNOLOGIES CO.,LTD.',
    label: 'Kat 1 PoE switch',
    model: 'TL-SG2210P',
    ports: [22, 80, 443],
  ),
  demoDevice(
    5,
    type: DeviceClass.accessPoint,
    vendor: 'Ubiquiti Inc',
    hostname: 'ap-lobi',
    ports: [22],
  ),
  demoDevice(
    11,
    type: DeviceClass.ipCamera,
    vendor: _hik,
    label: 'Kamera 1, ana giriş',
    model: 'DS-2CD2143G2-I',
    ports: [80, 443, 554, 8000],
  ),
  demoDevice(
    12,
    type: DeviceClass.ipCamera,
    vendor: _hik,
    label: 'Kamera 2, kasa önü',
    model: 'DS-2CD2143G2-I',
    ports: [80, 443, 554, 8000],
  ),
  demoDevice(
    13,
    type: DeviceClass.ipCamera,
    vendor: _hik,
    label: 'Kamera 3, otopark girişi',
    model: 'DS-2CD2T47G2-L',
    ports: [23, 80, 554, 8000],
  ),
  demoDevice(
    14,
    type: DeviceClass.ipCamera,
    vendor: _dahua,
    model: 'IPC-HFW2831E',
    ports: [80, 554],
  ),
  demoDevice(
    15,
    type: DeviceClass.ipCamera,
    vendor: _dahua,
    model: 'IPC-HFW2831E',
    ports: [80, 554],
  ),
  demoDevice(
    16,
    type: DeviceClass.ipCamera,
    vendor: _dahua,
    label: 'Kamera 6, depo',
    model: 'IPC-HDW2431T',
    ports: [80, 554],
    online: false,
  ),
  demoDevice(
    30,
    type: DeviceClass.nvr,
    vendor: _hik,
    label: 'Kayıt cihazı',
    model: 'DS-7616NI-K2',
    ports: [80, 443, 554, 8000],
  ),
  demoDevice(
    64,
    type: DeviceClass.ipCamera,
    vendor: _hik,
    model: 'DS-2CD1043G0-I',
    ports: [80, 554, 8000],
  ),
  demoDevice(
    101,
    type: DeviceClass.computer,
    vendor: 'Dell Inc.',
    hostname: 'MUHASEBE-PC',
    ports: [139, 445, 3389],
  ),
  demoDevice(
    104,
    type: DeviceClass.computer,
    vendor: 'Hewlett Packard',
    hostname: 'KASA-1',
    ports: [139, 445],
  ),
  demoDevice(
    110,
    type: DeviceClass.printer,
    vendor: 'Brother Industries, LTD.',
    hostname: 'BRW-OFIS',
    model: 'HL-L2350DW',
    ports: [80, 631, 9100],
  ),
  demoDevice(118, type: DeviceClass.mobileDevice, vendor: 'Apple, Inc.'),
  demoDevice(
    121,
    type: DeviceClass.mediaDevice,
    vendor: 'Samsung Electronics Co.,Ltd',
    hostname: 'lobi-tv',
  ),
  demoDevice(137),
  demoDevice(
    200,
    type: DeviceClass.nas,
    vendor: 'Synology Incorporated',
    hostname: 'yedek-nas',
    ports: [22, 80, 443, 5000],
  ),
];

const demoNeighbor = L2Neighbor(
  protocol: L2DiscoveryProtocol.lldp,
  chassisId: '00:00:5E:00:53:02',
  portId: 'Gi1/0/7',
  systemName: 'kat1-poe',
  systemDescription: 'JetStream 8-Port Gigabit Smart Switch',
  capabilities: {L2Capability.bridge},
  managementIps: ['192.168.50.2'],
  vlan: 10,
);

final demoResult = ScanProgress(
  phase: ScanPhase.completed,
  scannedHosts: 254,
  totalHosts: 254,
  devices: demoDevices,
  l2Neighbors: const [demoNeighbor],
  elapsed: const Duration(seconds: 48),
);

final demoRunning = ScanProgress(
  phase: ScanPhase.discovering,
  scannedHosts: 131,
  totalHosts: 254,
  devices: demoDevices
      .where((d) => int.parse(d.ip.split('.').last) < 131)
      .toList(),
  elapsed: const Duration(seconds: 9),
);

/// En yeniden eskiye üç kayıt; son ikisinin farkı .64'ün katılmasıdır.
final demoScans = [
  ScanHistoryEntry(
    id: 3,
    scanDate: demoDate,
    devices: demoDevices,
    scanType: ScanType.extreme,
    duration: const Duration(seconds: 48),
    ranges: const ['192.168.50.0/24'],
    gatewayIp: '192.168.50.1',
    localIp: '192.168.50.101',
    neighbors: const [demoNeighbor],
  ),
  ScanHistoryEntry(
    id: 2,
    scanDate: DateTime(2026, 8, 13, 17, 5),
    devices: demoDevices.where((d) => !d.ip.endsWith('.64')).toList(),
    scanType: ScanType.extreme,
    duration: const Duration(seconds: 51),
    ranges: const ['192.168.50.0/24'],
  ),
  ScanHistoryEntry(
    id: 1,
    scanDate: DateTime(2026, 6, 2, 9, 15),
    devices: demoDevices.take(4).toList(),
    scanType: ScanType.simple,
    duration: const Duration(seconds: 19),
    ranges: const ['192.168.50.0/24'],
  ),
];

/// Kutudan yeni çıkmış kamera: fabrika adresinde, soruya yanıt veremiyor.
Device demoFreshCamera(int n) => Device(
  ip: '192.168.1.108',
  mac: _mac(n),
  vendor: _dahua,
  arpType: ArpEntryType.unknown,
  lastSeen: demoDate,
  classification: const DeviceClassification(
    deviceClass: DeviceClass.ipCamera,
    score: 100,
    model: 'IPC-HFW2831E',
    evidence: [
      ClassificationEvidence(
        reason: 'Üreticisinin kamera aramasına yanıt verdi',
        reasonEn: "Answered its maker's camera search",
        score: 100,
      ),
    ],
  ),
);

/// Kamera ekranı için: iki kamera fabrika adresinde, .17 kayıp, .64 eskiden
/// .65 idi, .16 yanıt vermiyor.
final demoCameraScans = [
  ScanHistoryEntry(
    id: 5,
    scanDate: demoDate,
    devices: [...demoDevices, demoFreshCamera(201), demoFreshCamera(202)],
    ranges: const ['192.168.50.0/24'],
    gatewayIp: '192.168.50.1',
    localIp: '192.168.50.101',
  ),
  ScanHistoryEntry(
    id: 4,
    scanDate: DateTime(2026, 8, 12, 16, 40),
    devices: [
      for (final d in demoDevices)
        d.ip == '192.168.50.64' ? d.copyWith(ip: '192.168.50.65') : d,
      demoDevice(
        17,
        type: DeviceClass.ipCamera,
        vendor: _hik,
        label: 'Kamera 7, arka kapı',
        model: 'DS-2CD2143G2-I',
        ports: [80, 554, 8000],
      ),
    ],
    ranges: const ['192.168.50.0/24'],
    gatewayIp: '192.168.50.1',
  ),
];

final demoIpHistory = [
  IpHistory.fromMap('00:00:5E:00:53:0B', {
    'vendor': _hik,
    'label': 'Kamera 1, ana giriş',
    'records': [
      {
        'ip': '192.168.50.11',
        'firstSeen': '2026-06-02T09:15:00',
        'lastSeen': '2026-08-14T10:30:00',
        'observationCount': 41,
      },
    ],
  }),
  IpHistory.fromMap('00:00:5E:00:53:76', {
    'vendor': 'Apple, Inc.',
    'records': [
      {
        'ip': '192.168.50.118',
        'firstSeen': '2026-08-12T09:15:00',
        'lastSeen': '2026-08-14T10:30:00',
        'observationCount': 4,
      },
      {
        'ip': '192.168.50.126',
        'firstSeen': '2026-08-02T09:15:00',
        'lastSeen': '2026-08-11T18:30:00',
        'observationCount': 6,
      },
    ],
  }),
];
