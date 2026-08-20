import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/providers.dart';
import '../../../services/settings_service.dart';
import '../../../utils/ip_utils.dart';
import '../../common/app_colors.dart';
import '../../common/app_styles.dart';
import '../../common/common_widgets.dart';

/// Tarama performansı ayarları.
///
/// Eskiden tek bir "ping timeout" kaydırıcısı vardı ve bu değer hem host
/// keşfi hem port taraması için kullanılıyordu. Keşfin hızlı, port
/// taramasının toleranslı olması gerektiği için ikisi ayrıldı.
class ScanPerformanceCard extends ConsumerStatefulWidget {
  const ScanPerformanceCard({
    super.key,
    required this.settingsService,
    required this.isDark,
  });

  final SettingsService settingsService;
  final bool isDark;

  @override
  ConsumerState<ScanPerformanceCard> createState() =>
      _ScanPerformanceCardState();
}

class _ScanPerformanceCardState extends ConsumerState<ScanPerformanceCard> {
  late int _probeTimeout;
  late int _portTimeout;
  late int _concurrency;
  late bool _resolveHostnames;
  late bool _scanCommonSubnets;

  @override
  void initState() {
    super.initState();
    _probeTimeout = widget.settingsService.getProbeTimeout();
    _portTimeout = widget.settingsService.getPortTimeout();
    _concurrency = widget.settingsService.getConcurrency();
    _resolveHostnames = widget.settingsService.getResolveHostnames();
    _scanCommonSubnets = widget.settingsService.getScanCommonSubnets();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonWidgets.sectionHeader(
          title: 'Tarama Performansı',
          icon: Icons.speed_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        CommonWidgets.modernCard(
          isDark: isDark,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                title: 'Keşif Zaman Aşımı',
                subtitle:
                    'Bir adresin yanıt vermesi için beklenecek süre. '
                    'Düşük değer taramayı hızlandırır ama yavaş cihazları '
                    'kaçırabilir.',
                value: _probeTimeout,
                min: SettingsService.minProbeTimeout,
                max: SettingsService.maxProbeTimeout,
                divisions: 28,
                unit: 'ms',
                color: AppColors.primary,
                isDark: isDark,
                onChanged: (value) => setState(() => _probeTimeout = value),
                onChangeEnd:
                    (value) => widget.settingsService.setProbeTimeout(value),
              ),
              const Divider(height: 32),
              _SliderRow(
                title: 'Port Tarama Zaman Aşımı',
                subtitle:
                    'Port bağlantısı için beklenecek süre. IP kameralar '
                    'genellikle daha uzun süreye ihtiyaç duyar.',
                value: _portTimeout,
                min: SettingsService.minPortTimeout,
                max: SettingsService.maxPortTimeout,
                divisions: 47,
                unit: 'ms',
                color: AppColors.purple,
                isDark: isDark,
                onChanged: (value) => setState(() => _portTimeout = value),
                onChangeEnd:
                    (value) => widget.settingsService.setPortTimeout(value),
              ),
              const Divider(height: 32),
              _SliderRow(
                title: 'Eşzamanlı Bağlantı',
                subtitle:
                    'Aynı anda denenecek adres sayısı. Çok yüksek değerler '
                    'işletim sisteminin soket limitine takılıp sonuçları '
                    'bozabilir.',
                value: _concurrency,
                min: SettingsService.minConcurrency,
                max: SettingsService.maxConcurrency,
                divisions: 15,
                unit: '',
                color: AppColors.emerald,
                isDark: isDark,
                onChanged: (value) => setState(() => _concurrency = value),
                onChangeEnd:
                    (value) => widget.settingsService.setConcurrency(value),
              ),
              const Divider(height: 32),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Cihaz Adlarını Çözümle',
                  style: AppStyles.cardTitle(isDark),
                ),
                subtitle: Text(
                  'Ters DNS ile cihaz adlarını bulmaya çalışır. '
                  'Taramayı biraz yavaşlatır.',
                  style: AppStyles.cardSubtitle(isDark),
                ),
                value: _resolveHostnames,
                onChanged: (value) {
                  setState(() => _resolveHostnames = value);
                  widget.settingsService.setResolveHostnames(value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Yaygın Ağları da Tara',
                  style: AppStyles.cardTitle(isDark),
                ),
                subtitle: Text(
                  widget.settingsService.capabilities.isMobile
                      ? 'Gelişmiş modda 12 yaygın ev/kurumsal ağı da tarar. '
                          'Mobilde 3000+ adres demektir; pili hızla tüketir.'
                      : 'Gelişmiş modda 12 yaygın ev/kurumsal ağı da tarar.',
                  style: AppStyles.cardSubtitle(isDark),
                ),
                value: _scanCommonSubnets,
                onChanged: (value) {
                  setState(() => _scanCommonSubnets = value);
                  widget.settingsService.setScanCommonSubnets(value);
                  ref.invalidate(scanConfigProvider);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.unit,
    required this.color,
    required this.isDark,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String title;
  final String subtitle;
  final int value;
  final int min;
  final int max;
  final int divisions;
  final String unit;
  final Color color;
  final bool isDark;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppStyles.cardTitle(isDark))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                unit.isEmpty ? '$value' : '$value $unit',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: AppStyles.cardSubtitle(isDark)),
        Slider(
          value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: divisions,
          activeColor: color,
          label: unit.isEmpty ? '$value' : '$value $unit',
          onChanged: (v) => onChanged(v.round()),
          onChangeEnd: (v) => onChangeEnd(v.round()),
        ),
      ],
    );
  }
}

/// Taranacak ağ aralıklarını ve ağ arayüzünü yönetir.
class ScanTargetCard extends ConsumerStatefulWidget {
  const ScanTargetCard({
    super.key,
    required this.settingsService,
    required this.isDark,
  });

  final SettingsService settingsService;
  final bool isDark;

  @override
  ConsumerState<ScanTargetCard> createState() => _ScanTargetCardState();
}

class _ScanTargetCardState extends ConsumerState<ScanTargetCard> {
  late List<String> _ranges;
  final _controller = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _ranges = List.of(widget.settingsService.getCustomRanges());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final interfaces = ref.watch(networkInterfacesProvider);
    final selected = ref.watch(selectedInterfaceProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonWidgets.sectionHeader(
          title: 'Taranacak Ağ',
          icon: Icons.lan_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        CommonWidgets.modernCard(
          isDark: isDark,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ağ Arayüzü', style: AppStyles.cardTitle(isDark)),
              const SizedBox(height: 4),
              Text(
                'Sanal makine adaptörleri (VMware, VirtualBox, WSL) otomatik '
                'olarak geri plana atılır. Yanlış ağ taranıyorsa buradan '
                'doğru arayüzü seçin.',
                style: AppStyles.cardSubtitle(isDark),
              ),
              const SizedBox(height: 12),

              interfaces.when(
                loading:
                    () => const Padding(
                      padding: EdgeInsets.all(8),
                      child: LinearProgressIndicator(),
                    ),
                error:
                    (error, _) => Text(
                      'Arayüzler listelenemedi: $error',
                      style: const TextStyle(color: AppColors.red),
                    ),
                data: (list) {
                  if (list.isEmpty) {
                    return const Text(
                      'Aktif ağ arayüzü bulunamadı.',
                      style: TextStyle(color: AppColors.amber),
                    );
                  }
                  return DropdownButtonFormField(
                    initialValue: selected ?? list.first,
                    isExpanded: true,
                    decoration: const InputDecoration(isDense: true),
                    items:
                        list
                            .map(
                              (iface) => DropdownMenuItem(
                                value: iface,
                                child: Text(
                                  iface.isVirtual
                                      ? '${iface.displayLabel} (sanal)'
                                      : iface.displayLabel,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                    onChanged: (iface) {
                      ref.read(selectedInterfaceProvider.notifier).state =
                          iface;
                      widget.settingsService.setSelectedInterface(iface?.name);
                    },
                  );
                },
              ),

              const Divider(height: 32),

              Text('Özel IP Aralıkları', style: AppStyles.cardTitle(isDark)),
              const SizedBox(height: 4),
              Text(
                'CIDR biçiminde aralık ekleyin (örn. 192.168.50.0/24). '
                'Aralık eklerseniz otomatik tespit devre dışı kalır.',
                style: AppStyles.cardSubtitle(isDark),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: '192.168.50.0/24',
                        errorText: _error,
                      ),
                      onSubmitted: (_) => _addRange(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _addRange,
                    icon: const Icon(Icons.add_rounded),
                    tooltip: 'Ekle',
                  ),
                ],
              ),

              if (_ranges.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      _ranges
                          .map(
                            (range) => Chip(
                              label: Text(range),
                              onDeleted: () => _removeRange(range),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _addRange() {
    final input = _controller.text.trim();
    if (input.isEmpty) return;

    // Aralık geçerli mi ve makul büyüklükte mi kontrol et.
    final error = _validateCidr(input);
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    if (_ranges.contains(input)) {
      setState(() => _error = 'Bu aralık zaten ekli');
      return;
    }

    setState(() {
      _ranges = [..._ranges, input];
      _error = null;
      _controller.clear();
    });
    widget.settingsService.setCustomRanges(_ranges);
    ref.invalidate(scanConfigProvider);
  }

  void _removeRange(String range) {
    setState(() => _ranges = _ranges.where((r) => r != range).toList());
    widget.settingsService.setCustomRanges(_ranges);
    ref.invalidate(scanConfigProvider);
  }
}

/// CIDR girdisini doğrular; hata varsa mesajı, geçerliyse null döner.
String? _validateCidr(String input) {
  if (!input.contains('/')) {
    return 'CIDR biçimi gerekli (örn. 192.168.1.0/24)';
  }
  if (IpUtils.tryParseCidr(input) == null) {
    return 'Geçersiz aralık veya çok geniş (en fazla 65536 adres)';
  }
  return null;
}
