import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/labels.dart';
import '../../models/device_model.dart';
import '../../models/l2_neighbor.dart';
import '../../providers/providers.dart';
import '../../utils/port_service_mapper.dart';
import '../design/device_visuals.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../screens/camera_address_screen.dart';
import '../screens/guide_screen.dart';
import 'device_photo.dart';
import 'network_map.dart';

/// Telefonda cihaz ayrıntısını tam sayfa açar.
void openDevicePage(
  BuildContext context,
  Device device, {
  bool readOnly = false,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        body: DeviceDetailView(
          device: device,
          readOnly: readOnly,
          showBack: true,
        ),
      ),
    ),
  );
}

/// Bir cihaz hakkında bilinen her şey.
///
/// [readOnly] geçmişteki bir taramanın kaydı içindir: o günkü hali gösterilir,
/// etiket ve fotoğraf değiştirilemez.
class DeviceDetailView extends ConsumerWidget {
  const DeviceDetailView({
    super.key,
    required this.device,
    this.readOnly = false,
    this.showBack = false,
  });

  final Device device;
  final bool readOnly;
  final bool showBack;

  static final _date = DateFormat('dd.MM.yyyy HH:mm');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);

    // Sayfa açıkken tarama ilerleyebilir ya da etiket değişebilir.
    final live = readOnly
        ? device
        : ref.watch(scannedDevicesProvider.select((d) => _find(d, device))) ??
              device;
    final classification = live.classification;
    final findings = PortServiceMapper.findingsFor(live.openPorts);
    final ranges = readOnly ? null : ref.watch(scanConfigProvider)?.ranges;
    final isOutside =
        ranges != null &&
        ranges.isNotEmpty &&
        !ranges.any((r) => r.contains(live.ip));
    final neighbor = readOnly
        ? null
        : ref.watch(l2NeighborsByIpProvider)[live.ip];

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Header(device: live, showBack: showBack, readOnly: readOnly),
        _Actions(device: live, joined: showBack, readOnly: readOnly),
        if (findings.isNotEmpty)
          NtBand(
            title: t.sectionFindings,
            children: [for (final f in findings) _Finding(info: f)],
          ),
        NtBand(
          title: t.sectionIdentity,
          children: [
            NtField(
              name: t.fieldMac,
              value: live.mac.isEmpty ? t.unknown : live.mac.toUpperCase(),
              copyable: live.mac.isNotEmpty,
            ),
            NtField(
              name: t.fieldVendor,
              value: live.hasKnownVendor ? live.vendor : t.unknown,
            ),
            if (classification.model case final model?)
              NtField(name: t.fieldModel, value: model, copyable: true),
            if (live.hostname case final host?)
              NtField(name: t.fieldHostname, value: host, copyable: true),
            NtField(
              name: t.fieldStatus,
              value: live.isOnline ? t.answering : t.notAnsweringDetail,
            ),
            if (live.responseTimeMs case final ms?)
              NtField(name: t.fieldResponse, value: '$ms ms'),
            if (live.arpType != ArpEntryType.unknown)
              NtField(name: t.fieldArp, value: live.arpType.labelOf(t)),
            if (live.firstSeen case final seen?)
              NtField(name: t.fieldFirstSeen, value: _date.format(seen)),
            if (live.lastSeen case final seen?)
              NtField(name: t.fieldLastSeen, value: _date.format(seen)),
            if (isOutside) ...[
              const SizedBox(height: 8),
              Text(
                t.outsideNetwork,
                style: NtText.small.copyWith(color: c.textSoft),
              ),
            ],
            if (classification.isUnknown && !live.hasKnownVendor) ...[
              const SizedBox(height: 8),
              Text(
                ref.watch(platformCapabilitiesProvider).isMobile
                    ? t.unknownWhyPhone
                    : t.unknownWhy,
                style: NtText.small.copyWith(color: c.textSoft),
              ),
            ],
          ],
        ),
        if (!classification.isUnknown && classification.evidence.isNotEmpty)
          NtBand(
            title: t.sectionType(classification.shownClass.labelOf(t)),
            children: [
              for (final evidence in classification.evidence)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(NtIcons.check, size: 20, color: c.good),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          evidence.reasonOf(t),
                          style: NtText.body.copyWith(color: c.text),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '+${evidence.score}',
                        style: NtText.strong.copyWith(color: c.textSoft),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                '${t.fieldConfidence}: '
                '${classification.confidence.labelOf(t)} '
                '(${classification.score}/100)',
                style: NtText.small.copyWith(color: c.textSoft),
              ),
              if (!readOnly) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(NtIcons.guide),
                  label: Text(t.openGuide),
                  onPressed: () => openGuideForDevice(context, ref, live),
                ),
              ],
            ],
          ),
        if (neighbor != null) _NeighborBand(neighbor: neighbor),
        NtBand(
          title: t.sectionPorts,
          children: live.openPorts.isEmpty
              ? [
                  Text(
                    t.noPortsChecked,
                    style: NtText.body.copyWith(color: c.textSoft),
                  ),
                ]
              : [for (final port in live.openPorts) _PortRow(port: port)],
        ),
        if (!readOnly && live.mac.isNotEmpty) DevicePhotoBand(mac: live.mac),
        if (readOnly)
          if (live.note case final note?)
            NtBand(
              title: t.noteField,
              children: [
                Text(note, style: NtText.body.copyWith(color: c.text)),
              ],
            )
          else
            const SizedBox.shrink()
        else
          _LabelBand(device: live),
        const SizedBox(height: 24),
      ],
    );
  }

  static Device? _find(List<Device> devices, Device wanted) {
    for (final d in devices) {
      if (d.ip == wanted.ip && d.mac == wanted.mac) return d;
    }
    return null;
  }
}

/// Üstte haritadaki yeri, altında adı ve adresi: tek bakışta doğru cihaz.
class _Header extends ConsumerWidget {
  const _Header({
    required this.device,
    required this.showBack,
    required this.readOnly,
  });

  final Device device;
  final bool showBack;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final name = _Name(device: device, onSheet: !showBack);
    if (!showBack) return name;

    final t = AppLocalizations.of(context);
    final devices = readOnly
        ? const <Device>[]
        : ref.watch(scannedDevicesProvider);
    final onMap = devices.any((d) => d.ip == device.ip);
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: fieldOverlayStyle,
      child: ColoredBox(
        color: c.field,
        child: Column(
          children: [
            Stack(
              children: [
                SizedBox(
                  height: top + (onMap ? 230 : 150),
                  width: double.infinity,
                  child: Padding(
                    padding: EdgeInsets.only(top: top),
                    child: onMap
                        ? ExcludeSemantics(
                            child: NetworkMap(
                              devices: devices,
                              gatewayIp: ref
                                  .watch(activeInterfaceProvider)
                                  ?.probableGateway,
                              selectedIp: device.ip,
                              focusSelected: true,
                            ),
                          )
                        : Center(child: DeviceDot(device: device, size: 84)),
                  ),
                ),
                Positioned(
                  left: 8,
                  top: top + 4,
                  child: IconButton(
                    tooltip: t.back,
                    style: IconButton.styleFrom(
                      backgroundColor: c.field.withValues(alpha: 0.8),
                      foregroundColor: c.onField,
                      shape: const CircleBorder(),
                    ),
                    icon: const Icon(NtIcons.back),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? c.surface
                    : c.page,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: name,
            ),
          ],
        ),
      ),
    );
  }
}

class _Name extends StatelessWidget {
  const _Name({required this.device, required this.onSheet});

  final Device device;

  /// Bilgisayarda harita zaten yanda; türün yuvarlağı adın yanına gelir.
  final bool onSheet;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final (prefix, last) = splitAddress(device.ip);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (onSheet) ...[
                DeviceDot(device: device, size: 48),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.titleOf(t),
                      style: NtText.title.copyWith(fontSize: 21, color: c.text),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      device.subtitleOf(t),
                      style: NtText.small.copyWith(color: c.textSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  label: device.ip,
                  header: true,
                  excludeSemantics: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: prefix,
                            style: NtText.number.copyWith(
                              fontSize: 23,
                              fontWeight: FontWeight.w400,
                              color: c.textSoft,
                            ),
                          ),
                          TextSpan(
                            text: last,
                            style: NtText.number.copyWith(
                              fontSize: 38,
                              color: c.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: '${t.copy}: ${t.fieldIp}',
                icon: const Icon(NtIcons.copy),
                onPressed: () =>
                    copyToClipboard(context, name: t.fieldIp, value: device.ip),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cihaza bağlanma kısayolları; yalnız açık olduğu bilinen porta.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.device,
    required this.joined,
    required this.readOnly,
  });

  final Device device;
  final bool readOnly;

  /// Başlığın kartına bitişik mi (telefon).
  final bool joined;

  /// Web arayüzünün adresi; web portu görülmediyse null.
  static Uri? webAddress(Device device) {
    for (final port in const [443, 80, 8443, 8080, 8000]) {
      if (!device.openPorts.contains(port)) continue;
      return switch (port) {
        443 => Uri.parse('https://${device.ip}'),
        80 => Uri.parse('http://${device.ip}'),
        8443 => Uri.parse('https://${device.ip}:$port'),
        _ => Uri.parse('http://${device.ip}:$port'),
      };
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final web = webAddress(device);
    final hasRtsp = device.openPorts.contains(554);
    final fill = joined && Theme.of(context).brightness == Brightness.dark
        ? c.surface
        : null;
    final canMove = !readOnly && canChangeAddress(device);
    if (web == null && !hasRtsp && !canMove) {
      return Container(
        height: 12,
        margin: const EdgeInsets.only(bottom: 12),
        color: fill,
      );
    }

    return Container(
      width: double.infinity,
      color: fill,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          if (web != null)
            FilledButton.icon(
              icon: const Icon(NtIcons.external),
              label: Text(t.openWeb),
              onPressed: () => openInBrowser(context, web),
            ),
          if (hasRtsp)
            OutlinedButton.icon(
              icon: const Icon(NtIcons.video),
              label: Text(t.copyRtsp),
              onPressed: () => copyToClipboard(
                context,
                name: t.rtspLabel,
                value: 'rtsp://${device.ip}:554/',
              ),
            ),
          if (canMove)
            OutlinedButton.icon(
              icon: const Icon(NtIcons.swap),
              label: Text(t.changeAddress),
              onPressed: () => openChangeAddress(context, device),
            ),
        ],
      ),
    );
  }
}

/// Adresi tarayıcıda açar; açılamazsa panoya kopyalayıp söyler.
Future<void> openInBrowser(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  final t = AppLocalizations.of(context);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    opened = false;
  }
  if (opened) return;
  await Clipboard.setData(ClipboardData(text: '$uri'));
  messenger.showSnackBar(SnackBar(content: Text(t.browserFailed('$uri'))));
}

class _Finding extends StatelessWidget {
  const _Finding({required this.info});

  final PortInfo info;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final isHigh = info.risk == PortRisk.high;
    final description = portDescription(t, info.port);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isHigh ? c.dangerFill : c.warningFill,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(NtIcons.warning, size: 22, color: isHigh ? c.danger : c.text),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${info.service} ${info.port}, '
                  '${(isHigh ? RiskLevel.high : RiskLevel.medium).labelOf(t).toLowerCase()}',
                  style: NtText.strong.copyWith(color: c.text),
                ),
                if (description != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: NtText.small.copyWith(color: c.text),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PortRow extends StatelessWidget {
  const _PortRow({required this.port});

  final int port;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              '$port',
              style: NtText.number.copyWith(fontSize: 17, color: c.text),
            ),
          ),
          Expanded(
            child: Text(
              PortServiceMapper.serviceName(port) ?? t.unknownService,
              style: NtText.body.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeighborBand extends StatelessWidget {
  const _NeighborBand({required this.neighbor});

  final L2Neighbor neighbor;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final n = neighbor;
    return NtBand(
      title: t.sectionNeighbor,
      children: [
        Text(
          t.neighborConfirmed(n.protocol.name.toUpperCase()),
          style: NtText.small.copyWith(color: c.textSoft),
        ),
        const SizedBox(height: 4),
        if (n.portId case final port?)
          NtField(name: t.fieldPort, value: port, copyable: true),
        if (n.systemName case final name?)
          NtField(name: t.fieldHostname, value: name, copyable: true),
        if (n.vlan case final vlan?) NtField(name: 'VLAN', value: '$vlan'),
        if (n.capabilities.isNotEmpty)
          NtField(
            name: t.fieldCapabilities,
            value: n.capabilities.map((x) => x.labelOf(t)).join(', '),
          ),
        if (n.platform case final platform?)
          NtField(name: t.fieldPlatform, value: platform, copyable: true),
        if (n.chassisId case final chassis?)
          NtField(name: t.fieldChassis, value: chassis, copyable: true),
        if (n.systemDescription case final software?)
          NtField(name: t.fieldSoftware, value: software),
      ],
    );
  }
}

class _LabelBand extends ConsumerStatefulWidget {
  const _LabelBand({required this.device});

  final Device device;

  @override
  ConsumerState<_LabelBand> createState() => _LabelBandState();
}

class _LabelBandState extends ConsumerState<_LabelBand> {
  late final _label = TextEditingController(text: widget.device.label ?? '');
  late final _note = TextEditingController(text: widget.device.note ?? '');
  var _dirty = false;

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  void _changed(String _) {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    await ref
        .read(scanControllerProvider.notifier)
        .labelDevice(widget.device, label: _label.text, note: _note.text);
    if (!mounted) return;
    setState(() => _dirty = false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(t.saved), duration: const Duration(seconds: 2)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return NtBand(
      title: t.sectionLabel,
      children: [
        TextField(
          controller: _label,
          onChanged: _changed,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: t.labelField,
            hintText: t.labelHint,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          onChanged: _changed,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: t.noteField,
            hintText: t.noteHint,
            alignLabelWithHint: true,
          ),
        ),
        if (widget.device.mac.isEmpty) ...[
          const SizedBox(height: 10),
          Text(
            t.labelNotPersistent,
            style: NtText.small.copyWith(color: c.textSoft),
          ),
        ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _dirty ? _save : null,
            child: Text(t.save),
          ),
        ),
      ],
    );
  }
}
