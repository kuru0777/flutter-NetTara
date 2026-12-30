import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/ip_history_model.dart';
import '../../models/scan_history_model.dart';
import '../../providers/providers.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import 'comparison_screen.dart';
import 'history_detail_screen.dart';

/// Geçmiş taramalar ve cihazların zaman içindeki IP'leri.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  var _devices = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return NtPage(
      header: NtHeader(
        title: t.navHistory,
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: c.onField),
            icon: const Icon(NtIcons.compare),
            label: Text(t.compare),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ComparisonScreen()),
            ),
          ),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: NtSegments<bool>(
            values: const [false, true],
            selected: _devices,
            labelOf: (v) => v ? t.historyDevices : t.historyScans,
            onSelected: (v) => setState(() => _devices = v),
            onField: true,
          ),
        ),
      ),
      children: _devices ? _deviceRows(t) : _scanRows(t),
    );
  }

  List<Widget> _load<T>(
    AppLocalizations t,
    AsyncValue<List<T>> value,
    List<Widget> Function(List<T> items) build,
  ) => value.when(
    skipLoadingOnReload: true,
    loading: () => const [LinearProgressIndicator()],
    error: (e, _) => [
      NtNotice(
        icon: NtIcons.warning,
        body: t.historyLoadFailed('$e'),
        tone: NtTone.danger,
        margin: const EdgeInsets.all(16),
      ),
    ],
    data: build,
  );

  List<Widget> _scanRows(AppLocalizations t) => _load(
    t,
    ref.watch(scanHistoryProvider),
    (scans) => scans.isEmpty
        ? [
            NtEmpty(
              icon: NtIcons.history,
              title: t.historyEmpty,
              body: t.historyEmptyHint,
            ),
          ]
        : [for (final scan in scans) _ScanRow(scan: scan)],
  );

  List<Widget> _deviceRows(AppLocalizations t) => _load(
    t,
    ref.watch(ipHistoryProvider),
    (devices) => devices.isEmpty
        ? [
            NtEmpty(
              icon: NtIcons.swap,
              title: t.historyDevicesEmpty,
              body: t.historyDevicesEmptyHint,
            ),
          ]
        : [for (final device in devices) _DeviceHistoryRow(history: device)],
  );
}

/// "23 cihaz, Ekstrem, 2 dk 10 sn"
String scanSummary(AppLocalizations t, ScanHistoryEntry scan) => [
  t.scanHeadline(scan.deviceCount),
  if (scan.scanType case final type?) type.labelOf(t),
  if (scan.duration case final duration?) shortDuration(t, duration),
].join(', ');

final scanDateFormat = DateFormat('dd.MM.yyyy HH:mm');

class _ScanRow extends StatelessWidget {
  const _ScanRow({required this.scan});

  final ScanHistoryEntry scan;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Material(
      color: c.surface,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HistoryDetailScreen(scan: scan),
          ),
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scanDateFormat.format(scan.scanDate),
                      style: NtText.section.copyWith(color: c.text),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      scanSummary(t, scan),
                      style: NtText.small.copyWith(color: c.textSoft),
                    ),
                  ],
                ),
              ),
              Icon(NtIcons.chevronRight, color: c.textSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bir cihazın aldığı IP'ler; dokununca liste açılır.
class _DeviceHistoryRow extends StatefulWidget {
  const _DeviceHistoryRow({required this.history});

  final IpHistory history;

  @override
  State<_DeviceHistoryRow> createState() => _DeviceHistoryRowState();
}

class _DeviceHistoryRowState extends State<_DeviceHistoryRow> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final h = widget.history;
    final window = h.observationWindow;
    final changing = h.type == IpAddressType.dynamic;

    return Material(
      color: c.surface,
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          h.titleOf(t),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NtText.strong.copyWith(color: c.text),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${h.currentIp ?? ''}, ${h.type.labelOf(t)}',
                          style: NtText.small.copyWith(color: c.textSoft),
                        ),
                      ],
                    ),
                  ),
                  if (changing)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        t.distinctIps(h.distinctIpCount),
                        style: NtText.label.copyWith(color: c.text),
                      ),
                    ),
                  const SizedBox(width: 6),
                  Icon(
                    _open ? NtIcons.chevronUp : NtIcons.chevronDown,
                    color: c.textSoft,
                  ),
                ],
              ),
              if (_open) ...[
                const SizedBox(height: 10),
                NtField(
                  name: t.fieldMac,
                  value: h.macAddress.toUpperCase(),
                  copyable: true,
                ),
                NtField(
                  name: t.fieldConfidence,
                  value:
                      '${h.confidence.labelOf(t)}, '
                      '${window.inDays > 0 ? t.observedDays(window.inDays) : t.observedHours(window.inHours)}',
                ),
                for (final record in h.ipRecords)
                  NtField(
                    name: record.ip,
                    value:
                        '${scanDateFormat.format(record.lastSeen)}, '
                        '${t.seenTimes(record.observationCount)}',
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
