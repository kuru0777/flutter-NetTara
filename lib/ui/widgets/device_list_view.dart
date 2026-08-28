import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../models/scan_progress.dart';
import '../../providers/providers.dart';
import '../../utils/port_service_mapper.dart';
import '../common/app_colors.dart';
import '../common/common_widgets.dart';
import 'device_card.dart';
import 'device_detail_sheet.dart';
import 'device_icon_resolver.dart';

/// Geniş masaüstü penceresinde master-detail (iki panel) düzenine geçilen
/// genişlik. Ev ekranı bu eşikte kabuğu değiştirir; liste de bu eşikte
/// tek-sütun seçilebilir satırlara ([DeviceListView.masterDetailMode]) döner.
const double kMasterDetailBreakpoint = 1000;

// Masaüstü liste ızgarası kolon genişlikleri (mockup B). [DeviceRowHeader] ve
// [DeviceRowTile] aynı değerleri kullanır ki başlık satırlarla hizalansın.
const double _kColIp = 132;
const double _kColType = 118;
const double _kColRisk = 76;
const double _kColGap = 12;
// Satırın sol kenarı: 3px seçim şeridi + 13px iç boşluk = 16px. Başlık
// kolonlarının hizalanması için başlık de 16px soldan başlar.
const double _kRowLeadIndent = 16;

/// Tarama sonucundaki cihazları listeler.
class DeviceListView extends ConsumerWidget {
  const DeviceListView({super.key, this.masterDetailMode = false});

  /// Masaüstü kabuğunda sol panel modu: tek sütun, mockup-B kompakt satırlar
  /// ve seçilebilir kartlar. Detay artık listenin içinde değil, sağdaki
  /// kalıcı [DeviceDetailPane]'de açılır.
  final bool masterDetailMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(scanControllerProvider);
    final devices = ref.watch(filteredDevicesProvider);
    final allDevices = ref.watch(scannedDevicesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Henüz hiç tarama yapılmamış.
    if (progress.phase == ScanPhase.idle && allDevices.isEmpty) {
      return SliverToBoxAdapter(
        child: CommonWidgets.emptyState(
          title: 'Ağ Taraması',
          message: 'Ağınızdaki cihazları görmek için tarama butonuna basın',
          icon: Icons.network_check_rounded,
          isDark: isDark,
          iconColor: AppColors.primary,
        ),
      );
    }

    // Tarama bitti ama hiç cihaz yok.
    if (allDevices.isEmpty && progress.phase.isTerminal) {
      return SliverToBoxAdapter(
        child: CommonWidgets.emptyState(
          title:
              progress.phase == ScanPhase.cancelled
                  ? 'Tarama Durduruldu'
                  : 'Cihaz Bulunamadı',
          message:
              progress.phase == ScanPhase.cancelled
                  ? 'Tarama tamamlanmadan durduruldu'
                  : 'Ağda yanıt veren cihaz bulunamadı. Zaman aşımı süresini '
                      'Ayarlar\'dan artırmayı deneyin.',
          icon: Icons.search_off_rounded,
          isDark: isDark,
        ),
      );
    }

    // Tarama sürüyor, henüz sonuç yok.
    if (allDevices.isEmpty) {
      return SliverToBoxAdapter(
        child: CommonWidgets.emptyState(
          title: 'Taranıyor',
          message: 'Cihazlar bulundukça burada listelenecek',
          icon: Icons.radar_rounded,
          isDark: isDark,
          iconColor: AppColors.primary,
        ),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: DeviceListToolbar(
            visibleCount: devices.length,
            totalCount: allDevices.length,
          ),
        ),
        if (devices.isEmpty)
          SliverToBoxAdapter(
            child: CommonWidgets.emptyState(
              title: 'Eşleşme Yok',
              message: 'Arama ve filtrelerinizi değiştirmeyi deneyin',
              icon: Icons.filter_alt_off_rounded,
              isDark: isDark,
            ),
          )
        else if (masterDetailMode) ...[
          // Masaüstü kabuğunda sol panel: sütun başlığı + tek sütun seçilebilir
          // kompakt satırlar. Detay sağdaki kalıcı [DeviceDetailPane]'de açılır.
          SliverToBoxAdapter(child: DeviceRowHeader(isDark: isDark)),
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 24),
            sliver: _MasterDetailList(devices: devices, isDark: isDark),
          ),
        ] else
          SliverPadding(
            padding: const EdgeInsets.only(top: 8, bottom: 20),
            // Masaüstü pencereleri telefondan çok daha geniştir; tek
            // sütunlu liste orada ekranın büyük kısmını boş bırakır.
            // Genişliğe göre sütun sayısı ayarlanır.
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.crossAxisExtent;
                final columns = _columnsFor(width);

                if (columns == 1) {
                  return SliverList.builder(
                    itemCount: devices.length,
                    itemBuilder:
                        (context, index) => _card(ref, devices[index], isDark),
                  );
                }

                // Kart yüksekliği değişkendir (MAC satırı, "yanıt vermiyor"
                // çipi, 1-2 satıra taşan portlar). Sabit yükseklikli bir grid
                // hücresi (mainAxisExtent) yüksek kartlarda taşmaya yol açar;
                // bunun yerine her kartın kendi boyunu aldığı sütun tabanlı
                // (masonry) yerleşim kullanılır.
                return SliverToBoxAdapter(
                  child: _DeviceMasonry(
                    devices: devices,
                    columns: columns,
                    buildCard: (device) => _card(ref, device, isDark),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  /// Ekran genişliğine göre cihaz kartı sütun sayısı.
  ///
  /// Yalnızca [masterDetailMode] kapalıyken (telefon/dar pencere, genişlik
  /// [kMasterDetailBreakpoint]'in altında) kullanılır; o yüzden iki sütun üst
  /// sınırdır. Geniş masaüstü zaten master-detail'e sapar.
  static int _columnsFor(double width) {
    if (width >= 900) return 2;
    return 1;
  }

  Widget _card(WidgetRef ref, Device device, bool isDark) {
    return DeviceCard(
      key: ValueKey('${device.mac}|${device.ip}'),
      device: device,
      isDark: isDark,
      onLabelChanged:
          (label, note) => _saveDeviceLabel(ref, device.mac, label, note),
    );
  }
}

/// Cihaza kullanıcı etiketi/notu kaydeder (liste ve detay paneli ortak).
Future<void> _saveDeviceLabel(
  WidgetRef ref,
  String mac,
  String? label,
  String? note,
) async {
  if (mac.isEmpty) return;
  await ref
      .read(historyServiceProvider)
      .setDeviceLabel(mac, label: label, note: note);
  ref.invalidate(ipHistoryProvider);
}

/// Masaüstü sol panelindeki seçilebilir cihaz listesi (sliver).
///
/// Seçim izlemesini burada tutar; böylece bir cihaz seçilince yalnızca liste
/// yeniden çizilir, tüm [DeviceListView] değil.
class _MasterDetailList extends ConsumerWidget {
  const _MasterDetailList({required this.devices, required this.isDark});

  final List<Device> devices;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDeviceProvider);
    final selectedKey = selected == null ? null : deviceSelectionKey(selected);

    return SliverList.builder(
      itemCount: devices.length,
      itemBuilder: (context, index) {
        final device = devices[index];
        final key = deviceSelectionKey(device);
        return DeviceRowTile(
          key: ValueKey(key),
          device: device,
          isDark: isDark,
          selected: selectedKey == key,
          onTap: () => ref.read(selectedDeviceKeyProvider.notifier).set(key),
        );
      },
    );
  }
}

/// Masaüstü liste kolonlarının başlığı (mockup B): IP ADRESİ · CİHAZ/ÜRETİCİ ·
/// TÜR · RİSK. Kolon genişlikleri [DeviceRowTile] ile paylaşılır ki hizalansın.
class DeviceRowHeader extends StatelessWidget {
  const DeviceRowHeader({super.key, required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
      color: AppColors.slate400,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(_kRowLeadIndent, 10, 14, 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color:
                isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(width: _kColIp, child: Text('IP ADRESİ', style: style)),
          const SizedBox(width: _kColGap),
          Expanded(child: Text('CİHAZ / ÜRETİCİ', style: style)),
          const SizedBox(width: _kColGap),
          SizedBox(width: _kColType, child: Text('TÜR', style: style)),
          const SizedBox(width: 8),
          SizedBox(
            width: _kColRisk,
            child: Text('RİSK', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

/// Masaüstü master-detail sol panelinde mockup B'ye göre kompakt cihaz satırı:
/// düz zemin, ince alt çizgi, sol sütunda mono IP · renkli ikon + ad/MAC ·
/// tür çipi · risk pili. Telefondaki hacimli [DeviceCard]'ın masaüstü karşılığı.
class DeviceRowTile extends StatelessWidget {
  const DeviceRowTile({
    super.key,
    required this.device,
    required this.isDark,
    required this.selected,
    required this.onTap,
  });

  final Device device;
  final bool isDark;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final classification = device.classification;
    final classColor = DeviceClassChip.colorFor(classification.deviceClass);
    final risk = PortServiceMapper.assessDevice(device.openPorts);
    final textColor = isDark ? Colors.white : AppColors.slate900;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 11, 14, 11),
          decoration: BoxDecoration(
            color:
                selected
                    ? AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.08)
                    : null,
            border: Border(
              left: BorderSide(
                color: selected ? AppColors.primary : Colors.transparent,
                width: 3,
              ),
              bottom: BorderSide(
                color:
                    isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : AppColors.slate400.withValues(alpha: 0.16),
              ),
            ),
          ),
          child: Row(
            children: [
              // IP — sabit genişlikli mono kolon (mockup B sol sütun).
              SizedBox(
                width: _kColIp,
                child: Text(
                  device.ip,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: device.isOnline ? textColor : AppColors.slate400,
                  ),
                ),
              ),
              const SizedBox(width: _kColGap),
              // Renkli tür ikonu + ad / MAC (esner).
              Expanded(
                child: Row(
                  children: [
                    _RowIcon(device: device, color: classColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            device.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                          if (device.mac.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              device.mac,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                color: AppColors.slate400,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _kColGap),
              // Tür kolonu — çip ya da tespit edilemediyse "—".
              SizedBox(
                width: _kColType,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child:
                      classification.isUnknown
                          ? const Text(
                            '—',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.slate400,
                            ),
                          )
                          : _MiniChip(
                            label: classification.deviceClass.label,
                            color: classColor,
                            radius: 6,
                            maxWidth: _kColType,
                          ),
                ),
              ),
              const SizedBox(width: 8),
              // Risk kolonu — her zaman görünür (Güvenli dahil), sağa yaslı.
              SizedBox(
                width: _kColRisk,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _MiniChip(
                    label: risk.label,
                    color: RiskBadge.colorFor(risk),
                    radius: 999,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [DeviceRowTile] için 32px yuvarlatılmış gradyan tür ikonu.
class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.device, required this.color});

  final Device device;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Yanıt vermeyen cihazlar soluk.
    final base = device.isOnline ? color : color.withValues(alpha: 0.45);
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, base.withValues(alpha: 0.72)],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        DeviceIconResolver.getIconForDevice(device),
        size: 17,
        color: Colors.white,
      ),
    );
  }
}

/// [DeviceRowTile] satırındaki küçük çip (tür = radius 6, risk = pill 999).
class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    required this.color,
    required this.radius,
    this.maxWidth,
  });

  final String label;
  final Color color;
  final double radius;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      constraints:
          maxWidth == null ? null : BoxConstraints(maxWidth: maxWidth!),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Masaüstü kabuğunda sağdaki kalıcı detay paneli: seçili cihazın detayını
/// gösterir, seçim yoksa boş durum. (Telefonda kullanılmaz; orada detay
/// alttan açılan sayfada gösterilir.)
class DeviceDetailPane extends ConsumerWidget {
  const DeviceDetailPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = ref.watch(selectedDeviceProvider);

    if (selected == null) return _EmptyDetail(isDark: isDark);

    return DeviceDetailView(
      // Farklı cihaz seçilince taze durum: foto ve etiket yeniden yüklensin
      // diye kimliğe bağlı anahtar.
      key: ValueKey(deviceSelectionKey(selected)),
      device: selected,
      onLabelChanged:
          (label, note) => _saveDeviceLabel(ref, selected.mac, label, note),
    );
  }
}

/// Sağ panelde henüz cihaz seçilmediğinde gösterilen boş durum.
class _EmptyDetail extends StatelessWidget {
  const _EmptyDetail({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.ads_click_rounded,
            size: 46,
            color: isDark ? Colors.white24 : AppColors.slate400,
          ),
          const SizedBox(height: 12),
          Text(
            'Detayları görmek için bir cihaz seçin',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cihaz kartlarını, her kartın içeriğine göre boy aldığı sütunlara dağıtır.
///
/// Sabit yükseklikli `SliverGrid` hücreleri yüksek kartlarda taşmaya yol
/// açtığı için kullanılır. Kartlar sütunlara round-robin dağıtılır; böylece
/// ilk satır soldan sağa cihaz sırasını korur.
class _DeviceMasonry extends StatelessWidget {
  const _DeviceMasonry({
    required this.devices,
    required this.columns,
    required this.buildCard,
  });

  final List<Device> devices;
  final int columns;
  final Widget Function(Device device) buildCard;

  @override
  Widget build(BuildContext context) {
    final buckets = List.generate(columns, (_) => <Widget>[]);
    for (var i = 0; i < devices.length; i++) {
      buckets[i % columns].add(buildCard(devices[i]));
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final bucket in buckets)
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: bucket),
          ),
      ],
    );
  }
}

/// Arama kutusu, filtre anahtarları ve sıralama seçici.
class DeviceListToolbar extends ConsumerStatefulWidget {
  const DeviceListToolbar({
    super.key,
    required this.visibleCount,
    required this.totalCount,
  });

  final int visibleCount;
  final int totalCount;

  @override
  ConsumerState<DeviceListToolbar> createState() => _DeviceListToolbarState();
}

class _DeviceListToolbarState extends ConsumerState<DeviceListToolbar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(deviceSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sortMode = ref.watch(deviceSortModeProvider);
    final onlyWithPorts = ref.watch(showOnlyWithPortsProvider);
    final onlyOnline = ref.watch(showOnlyOnlineProvider);
    final query = ref.watch(deviceSearchQueryProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged:
                      (value) => ref
                          .read(deviceSearchQueryProvider.notifier)
                          .set(value),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'IP, MAC, üretici veya port ara',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon:
                        query.isEmpty
                            ? null
                            : IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _controller.clear();
                                ref
                                    .read(deviceSearchQueryProvider.notifier)
                                    .set('');
                              },
                            ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<DeviceSortMode>(
                tooltip: 'Sırala',
                initialValue: sortMode,
                icon: const Icon(Icons.sort_rounded),
                onSelected:
                    (mode) =>
                        ref.read(deviceSortModeProvider.notifier).set(mode),
                itemBuilder:
                    (context) =>
                        DeviceSortMode.values
                            .map(
                              (mode) => PopupMenuItem(
                                value: mode,
                                child: Text(mode.label),
                              ),
                            )
                            .toList(),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Dar ekranlarda iki filtre çipi + sayaç tek satıra sığmaz; çipler
          // Wrap ile alt satıra iner, cihaz sayacı sağ üstte sabit kalır.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChip(
                      label: 'Açık portu olanlar',
                      icon: Icons.lan_rounded,
                      selected: onlyWithPorts,
                      onSelected:
                          (value) => ref
                              .read(showOnlyWithPortsProvider.notifier)
                              .set(value),
                    ),
                    _FilterChip(
                      label: 'Sadece çevrimiçi',
                      icon: Icons.wifi_rounded,
                      selected: onlyOnline,
                      onSelected:
                          (value) => ref
                              .read(showOnlyOnlineProvider.notifier)
                              .set(value),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  widget.visibleCount == widget.totalCount
                      ? '${widget.totalCount} cihaz'
                      : '${widget.visibleCount}/${widget.totalCount}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
              ),
            ],
          ),

          // Sınıf filtresi yalnızca cihaz türü tespit edilebilmişse gösterilir.
          const _ClassFilterRow(),
        ],
      ),
    );
  }
}

/// Bulunan cihaz sınıflarına göre tek-seçimli filtre çubuğu.
class _ClassFilterRow extends ConsumerWidget {
  const _ClassFilterRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classes = ref.watch(availableDeviceClassesProvider);
    if (classes.isEmpty) return const SizedBox.shrink();

    final selected = ref.watch(deviceClassFilterProvider);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final deviceClass in classes) ...[
              _ClassFilterChip(
                deviceClass: deviceClass,
                selected: selected == deviceClass,
                onSelected: (value) {
                  ref
                      .read(deviceClassFilterProvider.notifier)
                      .set(value ? deviceClass : null);
                },
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClassFilterChip extends StatelessWidget {
  const _ClassFilterChip({
    required this.deviceClass,
    required this.selected,
    required this.onSelected,
  });

  final DeviceClass deviceClass;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final color = DeviceClassChip.colorFor(deviceClass);
    return FilterChip(
      selected: selected,
      onSelected: onSelected,
      avatar: Icon(
        DeviceIconResolver.iconForClass(deviceClass),
        size: 16,
        color: selected ? color : null,
      ),
      label: Text(deviceClass.label, style: const TextStyle(fontSize: 12)),
      selectedColor: color.withValues(alpha: 0.18),
      checkmarkColor: color,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: selected,
      onSelected: onSelected,
      avatar: Icon(icon, size: 16, color: selected ? AppColors.primary : null),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
