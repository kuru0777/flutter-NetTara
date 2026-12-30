import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/labels.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../models/l2_neighbor.dart';
import '../../providers/providers.dart';
import '../../utils/port_service_mapper.dart';
import '../design/device_visuals.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../screens/guide_screen.dart';
import 'device_photo.dart';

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
    final neighbor = readOnly
        ? null
        : ref.watch(l2NeighborsByIpProvider)[live.ip];

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Header(device: live, showBack: showBack),
        _Actions(device: live),
        const SizedBox(height: 10),
        if (findings.isNotEmpty)
          NtBand(
            title: t.sectionFindings,
            children: [for (final f in findings) _Finding(info: f)],
          ),
        NtBand(
          title: t.sectionIdentity,
          children: [
            NtField(name: t.fieldIp, value: live.ip, copyable: true),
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
          ],
        ),
        if (!classification.isUnknown && classification.evidence.isNotEmpty)
          NtBand(
            title: t.sectionType(classification.deviceClass.labelOf(t)),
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

/// Türün renginde dev etiket: merdivende tek bakışta doğru cihaz.
class _Header extends StatelessWidget {
  const _Header({required this.device, required this.showBack});

  final Device device;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final classification = device.classification;
    final deviceClass = classification.isUnknown
        ? DeviceClass.unknown
        : classification.deviceClass;
    final (prefix, last) = splitAddress(device.ip);
    const soft = Color(0xE6FFFFFF);

    return AnnotatedRegion(
      value: showBack ? SystemUiOverlayStyle.light : fieldOverlayStyle(context),
      child: Container(
        color: deviceClass.color,
        child: SafeArea(
          bottom: false,
          top: showBack,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, showBack ? 4 : 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showBack)
                  Transform.translate(
                    offset: const Offset(-12, 0),
                    child: IconButton(
                      tooltip: t.back,
                      color: Colors.white,
                      icon: const Icon(NtIcons.back),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                Semantics(
                  label: device.ip,
                  header: true,
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: prefix,
                                  style: NtText.number.copyWith(
                                    fontSize: 34,
                                    color: soft,
                                  ),
                                ),
                                TextSpan(
                                  text: last,
                                  style: NtText.number.copyWith(
                                    fontSize: 84,
                                    height: 0.9,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(deviceClass.icon, size: 56, color: Colors.white),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  device.titleOf(t),
                  style: NtText.section.copyWith(
                    fontSize: 26,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  device.subtitleOf(t),
                  style: NtText.body.copyWith(color: soft),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cihaza bağlanma kısayolları; yalnız açık olduğu bilinen porta.
class _Actions extends StatelessWidget {
  const _Actions({required this.device});

  final Device device;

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
    if (web == null && !hasRtsp) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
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
        borderRadius: BorderRadius.circular(8),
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
              style: NtText.number.copyWith(fontSize: 24, color: c.text),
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
