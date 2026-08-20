import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/device_model.dart';
import '../../models/device_class.dart';
import '../screens/guide_screen.dart';
import '../../utils/port_service_mapper.dart';
import '../common/app_colors.dart';
import 'device_card.dart';

/// Cihaz detaylarını gösteren ve kullanıcı etiketi girmeye izin veren panel.
///
/// Kamera montajcıları için etiketleme kritik: "192.168.1.64" yerine
/// "Kamera 3 - Otopark Girişi" görebilmek gerekiyor.
class DeviceDetailSheet extends ConsumerStatefulWidget {
  const DeviceDetailSheet({
    super.key,
    required this.device,
    this.onLabelChanged,
  });

  final Device device;
  final void Function(String? label, String? note)? onLabelChanged;

  @override
  ConsumerState<DeviceDetailSheet> createState() => _DeviceDetailSheetState();
}

class _DeviceDetailSheetState extends ConsumerState<DeviceDetailSheet> {
  late final TextEditingController _labelController;
  late final TextEditingController _noteController;
  var _dirty = false;

  static final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.device.label ?? '');
    _noteController = TextEditingController(text: widget.device.note ?? '');
  }

  @override
  void dispose() {
    _labelController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final device = widget.device;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final risk = PortServiceMapper.assessDevice(device.openPorts);
    final findings = PortServiceMapper.findingsFor(device.openPorts);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    device.displayName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                RiskBadge(risk: risk, compact: false),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              device.ip,
              style: TextStyle(
                fontSize: 15,
                fontFamily: 'monospace',
                color: isDark ? AppColors.slate400 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 20),

            _Section(
              title: 'Cihaz Bilgileri',
              icon: Icons.info_outline_rounded,
              children: [
                _DetailRow(
                  label: 'IP Adresi',
                  value: device.ip,
                  copyable: true,
                ),
                _DetailRow(
                  label: 'MAC Adresi',
                  value: device.mac.isEmpty ? '—' : device.mac,
                  copyable: device.mac.isNotEmpty,
                ),
                _DetailRow(label: 'Üretici', value: device.vendor),
                if (device.hostname != null)
                  _DetailRow(label: 'Ağ Adı', value: device.hostname!),
                _DetailRow(
                  label: 'Durum',
                  value:
                      device.isOnline
                          ? 'Çevrimiçi'
                          : 'ARP kaydı var, TCP yanıtı yok',
                ),
                if (device.responseTimeMs != null)
                  _DetailRow(
                    label: 'Yanıt Süresi',
                    value: '${device.responseTimeMs} ms',
                  ),
                _DetailRow(label: 'ARP Tipi', value: _arpLabel(device.arpType)),
                if (device.firstSeen != null)
                  _DetailRow(
                    label: 'İlk Görülme',
                    value: _dateFormat.format(device.firstSeen!),
                  ),
                if (device.lastSeen != null)
                  _DetailRow(
                    label: 'Son Görülme',
                    value: _dateFormat.format(device.lastSeen!),
                  ),
              ],
            ),

            if (!device.classification.isUnknown) ...[
              const SizedBox(height: 20),
              _Section(
                title: 'Cihaz Türü',
                icon: Icons.category_rounded,
                children: [
                  _DetailRow(
                    label: 'Tür',
                    value: device.classification.deviceClass.label,
                  ),
                  _DetailRow(
                    label: 'Güven',
                    value:
                        '${device.classification.confidence.label} '
                        '(${device.classification.score}/100)',
                  ),
                  if (device.classification.model != null)
                    _DetailRow(
                      label: 'Model',
                      value: device.classification.model!,
                      copyable: true,
                    ),
                  const SizedBox(height: 8),
                  // Sınıflandırmanın neye dayandığı gösterilmezse kullanıcı
                  // sonuca güvenip güvenmeyeceğini bilemez.
                  Text(
                    'Tespit gerekçeleri',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final item in device.classification.evidence)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  ', style: TextStyle(fontSize: 12)),
                          Expanded(
                            child: Text(
                              item.reason,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(
                            '+${item.score}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color:
                                  isDark
                                      ? AppColors.slate400
                                      : AppColors.slate600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        openGuideForDevice(context, ref, device);
                      },
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: const Text('Bu cihaz için kılavuzu aç'),
                    ),
                  ),
                ],
              ),
            ],

            if (device.openPorts.isNotEmpty) ...[
              const SizedBox(height: 20),
              _Section(
                title: 'Açık Portlar (${device.openPorts.length})',
                icon: Icons.lan_rounded,
                children: [
                  for (final port in device.openPorts)
                    _PortRow(port: port, isDark: isDark),
                ],
              ),
            ],

            if (findings.isNotEmpty) ...[
              const SizedBox(height: 20),
              _Section(
                title: 'Güvenlik Bulguları',
                icon: Icons.shield_rounded,
                iconColor: AppColors.amber,
                children: [
                  for (final finding in findings)
                    _FindingCard(finding: finding, isDark: isDark),
                ],
              ),
            ],

            const SizedBox(height: 20),
            _Section(
              title: 'Etiket ve Not',
              icon: Icons.label_outline_rounded,
              children: [
                TextField(
                  controller: _labelController,
                  onChanged: (_) => setState(() => _dirty = true),
                  decoration: const InputDecoration(
                    labelText: 'Cihaz etiketi',
                    hintText: 'Örn: Kamera 3 - Otopark Girişi',
                    prefixIcon: Icon(Icons.bookmark_outline_rounded),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteController,
                  onChanged: (_) => setState(() => _dirty = true),
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Not',
                    hintText: 'Kurulum tarihi, kablo etiketi, konum...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _dirty ? _save : null,
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('Kaydet'),
                  ),
                ),
                if (device.mac.isEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'MAC adresi okunamadığı için bu cihazın etiketi kalıcı '
                    'olarak saklanamaz.',
                    style: TextStyle(fontSize: 12, color: AppColors.amber),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  void _save() {
    widget.onLabelChanged?.call(
      _labelController.text.trim(),
      _noteController.text.trim(),
    );
    Navigator.of(context).pop();
  }

  static String _arpLabel(ArpEntryType type) {
    switch (type) {
      case ArpEntryType.dynamic:
        return 'Dinamik (DHCP)';
      case ArpEntryType.static:
        return 'Statik';
      case ArpEntryType.unknown:
        return 'Bilinmiyor';
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.children,
    this.iconColor,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: iconColor ?? AppColors.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          if (copyable)
            IconButton(
              iconSize: 16,
              visualDensity: VisualDensity.compact,
              tooltip: 'Kopyala',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$label kopyalandı'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _PortRow extends StatelessWidget {
  const _PortRow({required this.port, required this.isDark});

  final int port;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final info = PortServiceMapper.lookup(port);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 60,
            padding: const EdgeInsets.symmetric(vertical: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              port.toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              info?.service ?? 'Bilinmeyen servis',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _FindingCard extends StatelessWidget {
  const _FindingCard({required this.finding, required this.isDark});

  final PortInfo finding;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final color =
        finding.risk == PortRisk.high ? AppColors.red : AppColors.amber;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  finding.label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: color,
                  ),
                ),
                if (finding.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    finding.description!,
                    style: const TextStyle(fontSize: 12),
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
