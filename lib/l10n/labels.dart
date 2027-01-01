import 'package:intl/intl.dart';

import '../models/camera_report.dart';
import '../models/device_class.dart';
import '../models/device_model.dart';
import '../models/ip_history_model.dart';
import '../models/l2_neighbor.dart';
import '../models/poe_calculator.dart';
import '../models/scan_progress.dart';
import '../models/topology_graph.dart';
import '../providers/providers.dart' show DeviceSortMode;
import '../services/camera/camera_address_service.dart';
import '../services/camera/camera_http.dart';
import '../services/platform_capabilities.dart';
import '../services/scan_diff_service.dart';
import '../utils/vendor_name.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// Modellerdeki enum ve kodların kullanıcıya gösterilen karşılıkları.
///
/// Modeller ve servisler metin taşımaz; aynı veri iki dilde de gösterilebilsin
/// diye çeviri yalnızca burada yapılır.
extension DeviceClassText on DeviceClass {
  String labelOf(AppLocalizations t) => switch (this) {
    DeviceClass.ipCamera => t.classIpCamera,
    DeviceClass.nvr => t.classNvr,
    DeviceClass.managedSwitch => t.classSwitch,
    DeviceClass.router => t.classRouter,
    DeviceClass.accessPoint => t.classAccessPoint,
    DeviceClass.printer => t.classPrinter,
    DeviceClass.nas => t.classNas,
    DeviceClass.voipPhone => t.classVoip,
    DeviceClass.computer => t.classComputer,
    DeviceClass.mobileDevice => t.classMobile,
    DeviceClass.mediaDevice => t.classMedia,
    DeviceClass.smartHome => t.classSmartHome,
    DeviceClass.ups => t.classUps,
    DeviceClass.industrial => t.classIndustrial,
    DeviceClass.virtualMachine => t.classVm,
    DeviceClass.unknown => t.classUnknown,
  };

  /// "7 IP kamera": cümle içinde, dilin çoğul kuralıyla.
  String countedOf(AppLocalizations t, int n) => switch (this) {
    DeviceClass.ipCamera => t.countIpCamera(n),
    DeviceClass.nvr => t.countNvr(n),
    DeviceClass.managedSwitch => t.countSwitch(n),
    DeviceClass.router => t.countRouter(n),
    DeviceClass.accessPoint => t.countAccessPoint(n),
    DeviceClass.printer => t.countPrinter(n),
    DeviceClass.nas => t.countNas(n),
    DeviceClass.voipPhone => t.countVoip(n),
    DeviceClass.computer => t.countComputer(n),
    DeviceClass.mobileDevice => t.countMobile(n),
    DeviceClass.mediaDevice => t.countMedia(n),
    DeviceClass.smartHome => t.countSmartHome(n),
    DeviceClass.ups => t.countUps(n),
    DeviceClass.industrial => t.countIndustrial(n),
    DeviceClass.virtualMachine => t.countVm(n),
    DeviceClass.unknown => t.countUnknown(n),
  };
}

extension ConfidenceText on ClassificationConfidence {
  String labelOf(AppLocalizations t) => switch (this) {
    ClassificationConfidence.none => t.certaintyNone,
    ClassificationConfidence.low => t.certaintyLow,
    ClassificationConfidence.medium => t.certaintyMedium,
    ClassificationConfidence.high => t.certaintyHigh,
    ClassificationConfidence.confirmed => t.certaintyConfirmed,
  };
}

extension EvidenceText on ClassificationEvidence {
  /// Gerekçe katalogda iki dilde durur; eski kayıtlarda İngilizcesi yoktur.
  String reasonOf(AppLocalizations t) =>
      t.localeName == 'tr' ? reason : (reasonEn ?? reason);
}

extension RiskText on RiskLevel {
  String labelOf(AppLocalizations t) => switch (this) {
    RiskLevel.none => t.riskNone,
    RiskLevel.low => t.riskLow,
    RiskLevel.medium => t.riskMedium,
    RiskLevel.high => t.riskHigh,
  };
}

extension ScanTypeText on ScanType {
  String labelOf(AppLocalizations t) => switch (this) {
    ScanType.simple => t.modeSimple,
    ScanType.advanced => t.modeAdvanced,
    ScanType.extreme => t.modeExtreme,
  };
}

extension ArpTypeText on ArpEntryType {
  String labelOf(AppLocalizations t) => switch (this) {
    ArpEntryType.dynamic => t.arpDynamic,
    ArpEntryType.static => t.arpStatic,
    ArpEntryType.unknown => t.unknown,
  };
}

extension ScanPhaseText on ScanPhase {
  String labelOf(AppLocalizations t) => switch (this) {
    ScanPhase.idle => t.phaseIdle,
    ScanPhase.preparing => t.phasePreparing,
    ScanPhase.discovering => t.phaseDiscovering,
    ScanPhase.resolvingArp => t.phaseArp,
    ScanPhase.resolvingHostnames => t.phaseHostnames,
    ScanPhase.scanningPorts => t.phasePorts,
    ScanPhase.identifying => t.phaseIdentifying,
    ScanPhase.saving => t.phaseSaving,
    ScanPhase.completed => t.phaseCompleted,
    ScanPhase.cancelled => t.phaseCancelled,
    ScanPhase.failed => t.phaseFailed,
  };
}

extension ScanErrorText on ScanError {
  String messageOf(AppLocalizations t) => switch (kind) {
    ScanErrorKind.noNetwork => t.errorNoNetwork,
    ScanErrorKind.unexpected => t.errorUnexpected(detail ?? ''),
  };
}

extension ScanNoticeText on ScanNotice {
  String messageOf(AppLocalizations t) => switch (kind) {
    ScanNoticeKind.captureDriverMissing => t.noticePcapMissing,
    ScanNoticeKind.captureFailed => t.noticePcapFailed(detail ?? ''),
    ScanNoticeKind.discoverySilent => t.noticeDiscoverySilent,
  };
}

extension ChangeKindText on ChangeKind {
  String labelOf(AppLocalizations t) => switch (this) {
    ChangeKind.appeared => t.changeAppeared,
    ChangeKind.disappeared => t.changeDisappeared,
    ChangeKind.ipChanged => t.changeIp,
    ChangeKind.portsOpened => t.changePortsOpened,
    ChangeKind.portsClosed => t.changePortsClosed,
  };
}

extension DeviceChangeText on DeviceChange {
  String summaryOf(AppLocalizations t) {
    final name = device.titleOf(t);
    final ports = affectedPorts.join(', ');
    return switch (kind) {
      ChangeKind.appeared => t.changeSummaryAppeared(name, device.ip),
      ChangeKind.disappeared => t.changeSummaryDisappeared(name, device.ip),
      ChangeKind.ipChanged => t.changeSummaryIp(
        name,
        previousIp ?? '',
        device.ip,
      ),
      ChangeKind.portsOpened => t.changeSummaryOpened(name, device.ip, ports),
      ChangeKind.portsClosed => t.changeSummaryClosed(name, device.ip, ports),
    };
  }
}

extension CameraStateText on CameraState {
  String groupOf(AppLocalizations t) => switch (this) {
    CameraState.missing => t.cameraGroupMissing,
    CameraState.wrongNetwork => t.cameraGroupWrong,
    CameraState.sharedAddress => t.cameraGroupShared,
    CameraState.silent => t.cameraGroupSilent,
    CameraState.moved => t.cameraGroupMoved,
    CameraState.ok => t.cameraGroupOk,
  };

  String countedOf(AppLocalizations t, int n) => switch (this) {
    CameraState.missing => t.camerasMissing(n),
    CameraState.wrongNetwork => t.camerasWrongNetwork(n),
    CameraState.sharedAddress => t.camerasShared(n),
    CameraState.silent => t.camerasSilent(n),
    CameraState.moved || CameraState.ok => t.camerasAllOk(n),
  };
}

extension CameraStatusText on CameraStatus {
  /// Ne olduğu ve ne yapılacağı; yerindeki kamerada boş.
  List<String> hintsOf(AppLocalizations t) => [
    ?switch (state) {
      CameraState.missing => t.cameraMissingHint(_day.format(lastSeen)),
      CameraState.wrongNetwork => t.cameraWrongHint(helperAddress ?? ''),
      CameraState.silent => t.cameraSilentHint,
      CameraState.moved => t.cameraMovedHint(previousIp ?? ''),
      CameraState.sharedAddress || CameraState.ok => null,
    },
    if (sharedWith.isNotEmpty)
      t.cameraSharedHint(
        device.ip,
        // Sıra sabit: aynı adresteki kameralarda metin aynı çıkar.
        ([
          for (final d in [device, ...sharedWith])
            d.mac.isEmpty ? d.titleOf(t) : d.mac.toUpperCase(),
        ]..sort()).join(', '),
      ),
  ];

  static final _day = DateFormat('dd.MM.yyyy HH:mm');
}

extension AddressChangeStepText on AddressChangeStep {
  String labelOf(AppLocalizations t) => switch (this) {
    AddressChangeStep.checking => t.stepChecking,
    AddressChangeStep.borrowing => t.stepBorrowing,
    AddressChangeStep.signingIn => t.stepSigningIn,
    AddressChangeStep.writing => t.stepWriting,
    AddressChangeStep.finding => t.stepFinding,
  };
}

extension CameraErrorText on CameraException {
  String messageOf(AppLocalizations t, {required String newAddress}) =>
      switch (kind) {
        CameraErrorKind.unreachable ||
        CameraErrorKind.needsComputer => t.cameraErrorUnreachable,
        CameraErrorKind.wrongPassword => t.cameraErrorPassword,
        CameraErrorKind.forbidden => t.cameraErrorForbidden,
        CameraErrorKind.unsupported => t.cameraErrorUnsupported,
        CameraErrorKind.rejected => t.cameraErrorRejected(detail ?? '?'),
        CameraErrorKind.otherDevice => t.cameraErrorOther,
        CameraErrorKind.addressTaken => t.cameraErrorTaken(newAddress),
        CameraErrorKind.permissionDeclined => t.cameraErrorPermission,
        CameraErrorKind.temporaryAddressFailed => t.cameraErrorTemporary,
      };
}

extension IpAddressTypeText on IpAddressType {
  String labelOf(AppLocalizations t) => switch (this) {
    IpAddressType.static => t.ipStatic,
    IpAddressType.dynamic => t.ipDynamic,
    IpAddressType.unknown => t.ipUnknown,
  };
}

extension IpTypeConfidenceText on IpTypeConfidence {
  String labelOf(AppLocalizations t) => switch (this) {
    IpTypeConfidence.low => t.confidenceLow,
    IpTypeConfidence.medium => t.confidenceMedium,
    IpTypeConfidence.high => t.confidenceHigh,
  };
}

extension L2CapabilityText on L2Capability {
  String labelOf(AppLocalizations t) => switch (this) {
    L2Capability.other => t.capOther,
    L2Capability.repeater => t.capRepeater,
    L2Capability.bridge => t.capBridge,
    L2Capability.wlanAccessPoint => t.capAp,
    L2Capability.router => t.capRouter,
    L2Capability.telephone => t.capPhone,
    L2Capability.docsis => t.capDocsis,
    L2Capability.stationOnly => t.capStation,
    L2Capability.host => t.capHost,
  };
}

extension L2NeighborText on L2Neighbor {
  String titleOf(AppLocalizations t) => displayName ?? t.unknownNeighbor;
}

extension PoeStatusText on PoeBudgetStatus {
  String labelOf(AppLocalizations t) => switch (this) {
    PoeBudgetStatus.ok => t.poeOk,
    PoeBudgetStatus.tight => t.poeTight,
    PoeBudgetStatus.overBudget => t.poeOver,
  };

  String adviceOf(AppLocalizations t) => switch (this) {
    PoeBudgetStatus.ok => t.poeOkAdvice,
    PoeBudgetStatus.tight => t.poeTightAdvice,
    PoeBudgetStatus.overBudget => t.poeOverAdvice,
  };
}

extension PoeCameraText on PoeCamera {
  String labelOf(AppLocalizations t) => switch (this) {
    PoeCamera.fixed => t.poeFixed,
    PoeCamera.infrared => t.poeIr,
    PoeCamera.ptz => t.poePtz,
    PoeCamera.heated => t.poeHeater,
  };
}

extension DeviceSortModeText on DeviceSortMode {
  String labelOf(AppLocalizations t) => switch (this) {
    DeviceSortMode.ipAscending => t.sortIp,
    DeviceSortMode.vendorAscending => t.sortVendor,
    DeviceSortMode.riskDescending => t.sortRisk,
    DeviceSortMode.responseTime => t.sortResponse,
  };
}

extension DeviceText on Device {
  /// Üretici adının kısa hali; bilinmiyorsa null.
  String? get shortVendor => hasKnownVendor ? shortVendorName(vendor) : null;

  /// Listede gösterilecek ad: etiket > ağ adı > üretici > model > tür.
  String titleOf(AppLocalizations t) {
    final custom = label?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    final host = hostname?.trim() ?? '';
    if (host.isNotEmpty) return host;
    final vendorName = shortVendor;
    if (vendorName != null) return vendorName;
    final model = classification.model?.trim() ?? '';
    if (model.isNotEmpty) return model;
    if (!classification.isUnknown) return classification.deviceClass.labelOf(t);
    return t.unknownDevice;
  }

  /// Adın altındaki satır: tür ve adda geçmeyen marka/model.
  String subtitleOf(AppLocalizations t) {
    final title = titleOf(t);
    final parts = <String>[
      if (!classification.isUnknown) classification.deviceClass.labelOf(t),
      ?classification.model,
      ?shortVendor,
    ].where((p) => p.isNotEmpty && p != title).toSet().toList();
    if (parts.isEmpty) return isOnline ? t.answering : t.notAnswering;
    return parts.take(2).join(', ');
  }
}

extension IpHistoryText on IpHistory {
  String titleOf(AppLocalizations t) {
    final custom = label?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    final host = hostname?.trim() ?? '';
    if (host.isNotEmpty) return host;
    if (vendor.isEmpty || vendor == kUnknownVendor) return t.unknownDevice;
    return shortVendorName(vendor);
  }
}

extension TopoNodeText on TopoNode {
  String titleOf(AppLocalizations t, {required bool isMobile}) =>
      switch (this) {
        TopoNode(:final device?) => device.titleOf(t),
        TopoNode(kind: TopoNodeKind.host) =>
          isMobile ? t.thisPhone : t.thisComputer,
        TopoNode(:final label) when label.isNotEmpty => label,
        TopoNode(kind: TopoNodeKind.gateway) => t.gateway,
        _ => t.unknownNeighbor,
      };
}

extension CapabilitiesText on PlatformCapabilities {
  /// Bu platformda neyin eksik kalacağını anlatan metin; kısıt yoksa null.
  String? limitationOf(AppLocalizations t) => switch (formFactor) {
    PlatformFormFactor.desktop => null,
    PlatformFormFactor.mobile => t.mobileLimitBody,
    PlatformFormFactor.web => t.webLimitBody,
  };
}

/// Riskli sayılan portun neden riskli olduğu; bilinen açıklama yoksa null.
String? portDescription(AppLocalizations t, int port) => switch (port) {
  21 => t.port21,
  22 => t.port22,
  23 => t.port23,
  80 || 8000 || 8080 => t.port80,
  139 => t.port139,
  445 => t.port445,
  554 => t.port554,
  1883 => t.port1883,
  3389 => t.port3389,
  8899 => t.port8899,
  9100 => t.port9100,
  _ => null,
};

/// "3 dk 20 sn" gibi kısa süre.
String shortDuration(AppLocalizations t, Duration d) => d.inMinutes >= 1
    ? t.durationMinSec(d.inMinutes, d.inSeconds % 60)
    : t.durationSec(d.inSeconds);
