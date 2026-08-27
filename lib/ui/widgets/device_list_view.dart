import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../models/scan_progress.dart';
import '../../providers/providers.dart';
import '../common/app_colors.dart';
import '../common/common_widgets.dart';
import 'device_card.dart';
import 'device_detail_sheet.dart';
import 'device_icon_resolver.dart';

/// Geniş masaüstü penceresinde master-detail düzenine geçilen genişlik.
const double _masterDetailBreakpoint = 1000;

/// Tarama sonucundaki cihazları listeler.
class DeviceListView extends ConsumerWidget {
  const DeviceListView({super.key});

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
        else
          SliverPadding(
            padding: const EdgeInsets.only(top: 8, bottom: 20),
            // Masaüstü pencereleri telefondan çok daha geniştir; tek
            // sütunlu liste orada ekranın büyük kısmını boş bırakır.
            // Genişliğe göre sütun sayısı ayarlanır.
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.crossAxisExtent;

                // Geniş masaüstü: master-detail (sol liste | sağ detay).
                // Alttan açılan detay sayfası yerine kalıcı panel; kalan
                // dikey alanı doldurur, liste ve panel bağımsız kaydırılır.
                if (width >= _masterDetailBreakpoint) {
                  return SliverFillRemaining(
                    hasScrollBody: true,
                    child: _DesktopMasterDetail(
                      devices: devices,
                      isDark: isDark,
                    ),
                  );
                }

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
  /// Telefon ve dar pencerelerde tek sütun; geniş masaüstü pencerelerinde
  /// iki veya üç sütun.
  static int _columnsFor(double width) {
    if (width >= 1500) return 3;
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

/// Geniş masaüstünde cihaz listesi + kalıcı detay panelini yan yana gösterir.
///
/// Sol panel kendi içinde kayan cihaz listesi; bir karta tıklamak sağ panelde
/// o cihazın detayını açar (telefondaki alttan açılan sayfa yerine). Seçili
/// kart vurgulanır.
class _DesktopMasterDetail extends ConsumerWidget {
  const _DesktopMasterDetail({required this.devices, required this.isDark});

  final List<Device> devices;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDeviceProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 6,
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index];
              return DeviceCard(
                key: ValueKey('${device.mac}|${device.ip}'),
                device: device,
                isDark: isDark,
                selected: selected?.ip == device.ip,
                onTap:
                    () => ref
                        .read(selectedDeviceIpProvider.notifier)
                        .set(device.ip),
                onLabelChanged:
                    (label, note) =>
                        _saveDeviceLabel(ref, device.mac, label, note),
              );
            },
          ),
        ),
        VerticalDivider(
          width: 1,
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.slate400.withValues(alpha: 0.25),
        ),
        Expanded(
          flex: 4,
          child:
              selected == null
                  ? _EmptyDetail(isDark: isDark)
                  : DeviceDetailView(
                    // Farklı cihaz seçilince taze durum: foto ve etiket yeniden
                    // yüklensin diye kimliğe bağlı anahtar.
                    key: ValueKey(
                      selected.mac.isNotEmpty ? selected.mac : selected.ip,
                    ),
                    device: selected,
                    onLabelChanged:
                        (label, note) =>
                            _saveDeviceLabel(ref, selected.mac, label, note),
                  ),
        ),
      ],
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
