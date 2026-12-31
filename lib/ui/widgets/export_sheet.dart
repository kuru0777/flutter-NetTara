import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_model.dart';
import '../../providers/providers.dart';
import '../../services/export_service.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';

/// Rapor sayfasını açar: kime, kim hazırladı, hangi biçimde.
Future<void> showExportSheet(
  BuildContext context, {
  required List<Device> devices,
  required ReportInfo info,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (_) => _ExportSheet(devices: devices, info: info),
);

class _ExportSheet extends ConsumerStatefulWidget {
  const _ExportSheet({required this.devices, required this.info});

  final List<Device> devices;
  final ReportInfo info;

  @override
  ConsumerState<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<_ExportSheet> {
  final _customer = TextEditingController();
  late final _technician = TextEditingController(
    text: ref.read(settingsServiceProvider).value?.getTechnician() ?? '',
  );

  /// Hazırlanan biçim; sürerken düğmeler kilitlenir.
  ExportFormat? _working;

  @override
  void dispose() {
    _customer.dispose();
    _technician.dispose();
    super.dispose();
  }

  Future<void> _export(ExportFormat format) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _working = format);

    try {
      // Adı bir kez yazsın, sonraki raporda hazır gelsin.
      await ref
          .read(settingsServiceProvider)
          .value
          ?.setTechnician(_technician.text);
      final result = await ref
          .read(exportServiceProvider)
          .export(
            widget.devices,
            format: format,
            t: t,
            info: ReportInfo(
              scanDate: widget.info.scanDate,
              scanType: widget.info.scanType,
              networkLabel: widget.info.networkLabel,
              ranges: widget.info.ranges,
              customer: _customer.text,
              technician: _technician.text,
            ),
          );
      if (result == null) {
        if (mounted) setState(() => _working = null);
        return;
      }
      if (mounted) navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.wasShared ? t.reportReady : t.reportSaved(result.path),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (mounted) navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(t.reportFailed('$e'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final busy = _working != null;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.reportTitle, style: NtText.title.copyWith(color: c.text)),
            const SizedBox(height: 14),
            TextField(
              controller: _customer,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: t.reportCustomer,
                hintText: t.reportCustomerHint,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _technician,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: t.reportTechnician),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy ? null : () => _export(ExportFormat.pdf),
                icon: const Icon(NtIcons.pdf),
                label: Text(t.formatPdf),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.formatPdfHint,
              style: NtText.small.copyWith(color: c.textSoft),
            ),
            const SizedBox(height: 10),
            for (final format in ExportFormat.values)
              if (format != ExportFormat.pdf)
                _FormatRow(
                  format: format,
                  onTap: busy ? null : () => _export(format),
                ),
          ],
        ),
      ),
    );
  }
}

class _FormatRow extends StatelessWidget {
  const _FormatRow({required this.format, required this.onTap});

  final ExportFormat format;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final (icon, title, hint) = switch (format) {
      ExportFormat.pdf => (NtIcons.pdf, t.formatPdf, t.formatPdfHint),
      ExportFormat.csv => (NtIcons.csv, t.formatCsv, t.formatCsvHint),
      ExportFormat.json => (NtIcons.json, t.formatJson, t.formatJsonHint),
      ExportFormat.textReport => (NtIcons.text, t.formatText, t.formatTextHint),
    };
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            Icon(icon, color: c.text, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NtText.strong.copyWith(color: c.text)),
                  Text(hint, style: NtText.small.copyWith(color: c.textSoft)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
