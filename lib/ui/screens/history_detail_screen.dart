import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/scan_history_model.dart';
import '../../providers/providers.dart';
import '../../services/export_service.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/device_detail.dart';
import '../widgets/device_list.dart';
import '../widgets/export_sheet.dart';
import 'history_screen.dart';

/// Kayıtlı bir taramanın o günkü hali.
class HistoryDetailScreen extends ConsumerWidget {
  const HistoryDetailScreen({super.key, required this.scan});

  final ScanHistoryEntry scan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Scaffold(
      body: NtPage(
        header: NtHeader(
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
              onPressed: () => _delete(context, ref),
            ),
          ],
          child: Text(
            scanSummary(t, scan),
            style: NtText.body.copyWith(color: c.onFieldSoft),
          ),
        ),
        children: scan.devices.isEmpty
            ? [NtEmpty(icon: NtIcons.network, title: t.nothingFoundHeadline)]
            : [
                for (final device in scan.devices)
                  DeviceRow(
                    device: device,
                    onTap: () =>
                        openDevicePage(context, device, readOnly: true),
                  ),
              ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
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
