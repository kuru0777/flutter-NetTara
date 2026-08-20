import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/device_model.dart';
import '../../providers/providers.dart';
import '../../services/export_service.dart';

/// Cihaz listesini CSV / JSON / metin raporu olarak dışa aktarır.
///
/// README'nin kamera montajcıları için vaat ettiği "müşteri teslim raporu"
/// bu butonla üretilir.
class ExportButton extends ConsumerWidget {
  const ExportButton({
    super.key,
    required this.devices,
    this.scanDate,
    this.scanType,
    this.networkLabel,
    this.iconColor,
  });

  final List<Device> devices;
  final DateTime? scanDate;
  final ScanType? scanType;
  final String? networkLabel;
  final Color? iconColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = devices.isNotEmpty;

    return PopupMenuButton<ExportFormat>(
      enabled: enabled,
      tooltip: enabled ? 'Dışa aktar' : 'Dışa aktarılacak cihaz yok',
      icon: Icon(
        Icons.ios_share_rounded,
        color: iconColor ?? (enabled ? null : Theme.of(context).disabledColor),
      ),
      onSelected: (format) => _export(context, ref, format),
      itemBuilder:
          (context) =>
              ExportFormat.values
                  .map(
                    (format) => PopupMenuItem(
                      value: format,
                      child: Row(
                        children: [
                          Icon(_iconFor(format), size: 18),
                          const SizedBox(width: 12),
                          Text(format.label),
                        ],
                      ),
                    ),
                  )
                  .toList(),
    );
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    ExportFormat format,
  ) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final result = await ref
          .read(exportServiceProvider)
          .export(
            devices,
            format: format,
            scanDate: scanDate,
            scanType: scanType,
            networkLabel: networkLabel,
          );

      if (result == null) return; // Kullanıcı iptal etti.

      messenger.showSnackBar(
        SnackBar(
          content: Text('Rapor kaydedildi: ${result.path}'),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Dışa aktarma başarısız: $e')),
      );
    }
  }

  static IconData _iconFor(ExportFormat format) {
    switch (format) {
      case ExportFormat.csv:
        return Icons.table_chart_outlined;
      case ExportFormat.json:
        return Icons.data_object_rounded;
      case ExportFormat.textReport:
        return Icons.description_outlined;
    }
  }
}

/// Format seçim sayfasını açar ve seçilen formatta dışa aktarır.
///
/// Buton yerine tam genişlikte bir eylem gerektiğinde ([FloatingActionButton]
/// gibi) kullanılır.
Future<void> showExportSheet(
  BuildContext context,
  WidgetRef ref, {
  required List<Device> devices,
  DateTime? scanDate,
  ScanType? scanType,
  String? networkLabel,
}) async {
  if (devices.isEmpty) return;

  final format = await showModalBottomSheet<ExportFormat>(
    context: context,
    showDragHandle: true,
    builder:
        (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    const Icon(Icons.ios_share_rounded),
                    const SizedBox(width: 12),
                    Text(
                      'Raporu Dışa Aktar',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${devices.length} cihaz',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              for (final format in ExportFormat.values)
                ListTile(
                  leading: Icon(ExportButton._iconFor(format)),
                  title: Text(format.label),
                  subtitle: Text(_descriptionFor(format)),
                  onTap: () => Navigator.pop(context, format),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
  );

  if (format == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    final result = await ref
        .read(exportServiceProvider)
        .export(
          devices,
          format: format,
          scanDate: scanDate,
          scanType: scanType,
          networkLabel: networkLabel,
        );
    if (result == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text('Rapor kaydedildi: ${result.path}'),
        duration: const Duration(seconds: 4),
      ),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Dışa aktarma başarısız: $e')),
    );
  }
}

String _descriptionFor(ExportFormat format) {
  switch (format) {
    case ExportFormat.csv:
      return 'Excel ve Google Sheets ile açılabilir';
    case ExportFormat.json:
      return 'Başka sistemlere aktarım için makine okunur';
    case ExportFormat.textReport:
      return 'Müşteri teslimi için okunabilir özet rapor';
  }
}
