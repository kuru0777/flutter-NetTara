import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/address_plan.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../models/scan_history_model.dart';
import '../../models/topology_graph.dart';
import '../../providers/providers.dart';
import '../../services/export_service.dart';
import '../../utils/ip_utils.dart';
import '../design/device_visuals.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/address_panel.dart';
import '../widgets/device_detail.dart';
import '../widgets/device_list.dart';
import '../widgets/export_sheet.dart';
import '../widgets/link_tree.dart';
import '../widgets/zoomable_map.dart';
import 'history_screen.dart';

enum _View { map, devices, links, addresses }

/// Kayıtlı bir taramanın o günkü hali: harita, liste, bağlantılar, adresler.
class HistoryDetailScreen extends ConsumerStatefulWidget {
  const HistoryDetailScreen({super.key, required this.scan});

  final ScanHistoryEntry scan;

  @override
  ConsumerState<HistoryDetailScreen> createState() =>
      _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends ConsumerState<HistoryDetailScreen> {
  var _view = _View.map;

  /// Haritada bir kümeye dokunulunca liste o türe süzülür.
  DeviceClass? _type;

  ScanHistoryEntry get scan => widget.scan;

  void _open(Device device) => openDevicePage(context, device, readOnly: true);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final header = NtHeader(
      title: scanDateFormat.format(scan.scanDate),
      showBack: true,
      actions: [
        if (scan.devices.isNotEmpty)
          IconButton(
            tooltip: t.reportTitle,
            icon: const Icon(NtIcons.share),
            onPressed: () => showExportSheet(
              context,
              devices: scan.devices,
              info: ReportInfo(
                scanDate: scan.scanDate,
                scanType: scan.scanType,
                networkLabel: scan.ranges.isEmpty
                    ? null
                    : scan.ranges.length == 1
                    ? scan.ranges.first
                    : '${scan.ranges.first} +${scan.ranges.length - 1}',
                ranges: scan.ranges,
              ),
            ),
          ),
        IconButton(
          tooltip: t.deleteScan,
          icon: const Icon(NtIcons.trash),
          onPressed: () => _delete(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            scanSummary(t, scan),
            style: NtText.body.copyWith(color: c.onFieldSoft),
          ),
          if (scan.devices.isNotEmpty) ...[
            const SizedBox(height: 14),
            _viewPicker(t),
          ],
        ],
      ),
    );
    if (scan.devices.isNotEmpty && _view == _View.map) {
      return Scaffold(
        backgroundColor: c.field,
        body: Column(
          children: [
            header,
            Expanded(
              child: ZoomableMap(
                devices: scan.devices,
                gatewayIp: scan.gatewayIp,
                onOpenDevice: _open,
                onOpenGroup: (type) => setState(() {
                  _type = type;
                  _view = _View.devices;
                }),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: NtPage(
        header: header,
        children: scan.devices.isEmpty
            ? [NtEmpty(icon: NtIcons.network, title: t.nothingFoundHeadline)]
            : switch (_view) {
                _View.map => const [],
                _View.devices => _devices(t),
                _View.links => [
                  LinkTree(
                    graph: TopologyBuilder.build(
                      devices: scan.devices,
                      neighbors: scan.neighbors,
                      localIp: scan.localIp,
                      gatewayIp: scan.gatewayIp,
                    ),
                    onOpenDevice: _open,
                  ),
                ],
                _View.addresses => [
                  AddressPanelCard(
                    plan: AddressPlan.build(
                      ranges: [
                        for (final range in scan.ranges)
                          ?IpUtils.tryParseCidr(range),
                      ],
                      devices: scan.devices,
                    ),
                    onOpenDevice: _open,
                  ),
                ],
              },
      ),
    );
  }

  Widget _viewPicker(AppLocalizations t) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    // Sığmayan düğme ekranın kenarına kadar görünür, kaydırılabildiği anlaşılır.
    clipBehavior: Clip.none,
    child: Row(
      children: [
        for (final view in _View.values)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Builder(
              builder: (context) => NtChip(
                label: switch (view) {
                  _View.map => t.mapTitle,
                  _View.devices => t.historyDevices,
                  _View.links => t.mapLinks,
                  _View.addresses => t.mapAddresses,
                },
                selected: view == _view,
                onTap: () {
                  setState(() {
                    _view = view;
                    _type = null;
                  });
                  Scrollable.ensureVisible(
                    context,
                    alignment: 0.5,
                    duration: const Duration(milliseconds: 200),
                  );
                },
              ),
            ),
          ),
      ],
    ),
  );

  List<Widget> _devices(AppLocalizations t) {
    final type = _type;
    return [
      if (type != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              NtChip(
                label: t.filterAll,
                count: scan.devices.length,
                selected: false,
                onTap: () => setState(() => _type = null),
              ),
              NtChip(
                label: type.labelOf(t),
                fill: type.color,
                selected: true,
                onTap: () => setState(() => _type = null),
              ),
            ],
          ),
        ),
      for (final device in scan.devices)
        if (type == null || device.classification.shownClass == type)
          DeviceRow(device: device, onTap: () => _open(device)),
    ];
  }

  Future<void> _delete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final confirmed = await confirmDelete(
      context,
      title: AppLocalizations.of(context).deleteScan,
      body: scanDateFormat.format(scan.scanDate),
    );
    if (!confirmed) return;
    await ref.read(historyServiceProvider).deleteScan(scan.id);
    ref.invalidate(scanHistoryProvider);
    navigator.pop();
  }
}
