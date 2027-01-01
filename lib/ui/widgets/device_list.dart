import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_model.dart';
import '../../providers/providers.dart';
import '../../utils/port_service_mapper.dart';
import '../design/device_visuals.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';

/// Arama, sıralama ve tür filtreleri.
class DeviceFilters extends ConsumerStatefulWidget {
  const DeviceFilters({super.key});

  @override
  ConsumerState<DeviceFilters> createState() => _DeviceFiltersState();
}

class _DeviceFiltersState extends ConsumerState<DeviceFilters> {
  late final _controller = TextEditingController(
    text: ref.read(deviceSearchQueryProvider),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final query = ref.watch(deviceSearchQueryProvider);
    final sort = ref.watch(deviceSortModeProvider);
    final classes = ref.watch(availableDeviceClassesProvider);
    final stats = ref.watch(networkStatsProvider);
    final classFilter = ref.watch(deviceClassFilterProvider);
    final risky = ref.watch(showOnlyRiskyProvider);
    final online = ref.watch(showOnlyOnlineProvider);
    final noFilter = classFilter == null && !risky && !online;

    // Filtre başka yerden temizlenince kutu da boşalsın.
    ref.listen(deviceSearchQueryProvider, (_, next) {
      if (_controller.text != next) _controller.text = next;
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged: ref.read(deviceSearchQueryProvider.notifier).set,
                  textInputAction: TextInputAction.search,
                  style: NtText.body.copyWith(color: c.text),
                  decoration: InputDecoration(
                    hintText: t.searchHint,
                    fillColor: c.page,
                    prefixIcon: Icon(NtIcons.search, color: c.textSoft),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: t.clearFilters,
                            icon: const Icon(NtIcons.close, size: 20),
                            onPressed: () => ref
                                .read(deviceSearchQueryProvider.notifier)
                                .set(''),
                          ),
                  ),
                ),
              ),
              PopupMenuButton<DeviceSortMode>(
                tooltip: t.sort,
                initialValue: sort,
                icon: Icon(NtIcons.sort, color: c.text),
                onSelected: ref.read(deviceSortModeProvider.notifier).set,
                itemBuilder: (context) => [
                  for (final mode in DeviceSortMode.values)
                    PopupMenuItem(value: mode, child: Text(mode.labelOf(t))),
                ],
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            spacing: 8,
            children: [
              NtChip(
                label: t.filterAll,
                count: stats.totalDevices,
                selected: noFilter,
                onTap: () => clearDeviceFilters(ref),
              ),
              for (final deviceClass in classes)
                NtChip(
                  label: deviceClass.labelOf(t),
                  fill: deviceClass.color,
                  count: stats.countOf(deviceClass),
                  selected: classFilter == deviceClass,
                  onTap: () => ref
                      .read(deviceClassFilterProvider.notifier)
                      .set(classFilter == deviceClass ? null : deviceClass),
                ),
              if (stats.riskyDevices > 0)
                NtChip(
                  label: t.filterRisky,
                  icon: NtIcons.warning,
                  count: stats.riskyDevices,
                  selected: risky,
                  onTap: () =>
                      ref.read(showOnlyRiskyProvider.notifier).set(!risky),
                ),
              if (stats.onlineDevices != stats.totalDevices)
                NtChip(
                  label: t.filterOnline,
                  count: stats.onlineDevices,
                  selected: online,
                  onTap: () =>
                      ref.read(showOnlyOnlineProvider.notifier).set(!online),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

void clearDeviceFilters(WidgetRef ref) {
  ref.read(deviceSearchQueryProvider.notifier).set('');
  ref.read(deviceClassFilterProvider.notifier).set(null);
  ref.read(showOnlyRiskyProvider.notifier).set(false);
  ref.read(showOnlyOnlineProvider.notifier).set(false);
  ref.read(showOnlyWithPortsProvider.notifier).set(false);
}

/// Filtrelenmiş cihazlar, kaydırılan sayfanın parçası olarak.
///
/// Birden çok blok varsa etiketteki son hane tek başına yetmez; IP'ye göre
/// sıralıyken bloklar başlıkla ayrılır, diğer sıralamalarda satır tam adresi
/// yazar.
class DeviceSliverList extends ConsumerWidget {
  const DeviceSliverList({
    super.key,
    required this.onOpen,
    this.wide = false,
    this.selectedKey,
  });

  final ValueChanged<Device> onOpen;

  /// Masaüstünde MAC ve port sütunları da gösterilir.
  final bool wide;
  final String? selectedKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final devices = ref.watch(filteredDevicesProvider);
    final sort = ref.watch(deviceSortModeProvider);
    final newKeys = ref.watch(newDeviceKeysProvider);

    if (devices.isEmpty) {
      return SliverToBoxAdapter(
        child: NtEmpty(
          icon: NtIcons.filterOff,
          title: t.noMatch,
          body: t.noMatchHint,
          action: OutlinedButton(
            onPressed: () => clearDeviceFilters(ref),
            child: Text(t.clearFilters),
          ),
        ),
      );
    }

    final prefixes = {for (final d in devices) splitAddress(d.ip).$1};
    final grouped = prefixes.length > 1 && sort == DeviceSortMode.ipAscending;
    final rows = <Object>[];
    String? current;
    for (final device in devices) {
      final prefix = splitAddress(device.ip).$1;
      if (grouped && prefix != current) {
        rows.add('${prefix}x');
        current = prefix;
      }
      rows.add(device);
    }

    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row is String) return _BlockHeader(label: row);
        final device = row as Device;
        final key = deviceSelectionKey(device);
        return DeviceRow(
          key: ValueKey(key),
          device: device,
          wide: wide,
          isNew: newKeys.contains(key),
          selected: selectedKey == key,
          showAddress: prefixes.length > 1 && !grouped,
          onTap: () => onOpen(device),
        );
      },
    );
  }
}

class _BlockHeader extends StatelessWidget {
  const _BlockHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Semantics(
        header: true,
        child: Text(label, style: NtText.section.copyWith(color: c.text)),
      ),
    );
  }
}

/// Tek bir cihaz: yuvarlağı, adı ve dikkat isteyen bir şey varsa o.
class DeviceRow extends StatelessWidget {
  const DeviceRow({
    super.key,
    required this.device,
    required this.onTap,
    this.wide = false,
    this.isNew = false,
    this.selected = false,
    this.showAddress = false,
    this.divider = true,
  });

  final Device device;
  final VoidCallback? onTap;
  final bool wide;
  final bool isNew;
  final bool selected;
  final bool showAddress;

  /// Altında kendisine ait bir açıklama varsa çizgi onun altına çekilir.
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final risk = PortServiceMapper.assessDevice(device.openPorts);
    final isRisky = risk == RiskLevel.high;

    return Material(
      color: selected ? c.tint : c.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: wide ? 64 : 80),
          padding: EdgeInsets.fromLTRB(18, wide ? 8 : 12, 18, wide ? 8 : 12),
          decoration: divider
              ? BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                )
              : null,
          child: Row(
            children: [
              DeviceDot(device: device, size: wide ? 40 : 46),
              const SizedBox(width: 14),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            device.titleOf(t),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NtText.strong.copyWith(
                              fontSize: wide ? 14.5 : 15.5,
                              color: c.text,
                            ),
                          ),
                        ),
                        if (isNew) ...[
                          const SizedBox(width: 8),
                          _Badge(
                            text: t.newTag,
                            fill: c.accent,
                            color: c.onAccent,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showAddress
                          ? '${device.ip}, ${device.subtitleOf(t)}'
                          : device.subtitleOf(t),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NtText.small.copyWith(color: c.textSoft),
                    ),
                    if (!wide && (isRisky || !device.isOnline))
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: _Attention(
                          text: isRisky ? risk.labelOf(t) : t.notAnswering,
                          isRisk: isRisky,
                        ),
                      ),
                  ],
                ),
              ),
              if (wide) ...[
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: Text(
                    device.mac.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NtText.small.copyWith(color: c.textSoft),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    device.openPorts.join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NtText.small.copyWith(color: c.text),
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: isRisky || !device.isOnline
                      ? _Attention(
                          text: isRisky ? risk.labelOf(t) : t.notAnswering,
                          isRisk: isRisky,
                        )
                      : null,
                ),
              ],
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: wide ? 56 : 0),
                child: Text(
                  '.${splitAddress(device.ip).$2}',
                  textAlign: TextAlign.end,
                  style: NtText.number.copyWith(
                    fontSize: wide ? 18 : 22,
                    color: c.text,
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

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.fill, required this.color});

  final String text;
  final Color fill;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: NtText.label.copyWith(fontSize: 11.5, color: color),
    ),
  );
}

class _Attention extends StatelessWidget {
  const _Attention({required this.text, required this.isRisk});

  final String text;
  final bool isRisk;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final color = isRisk ? c.danger : c.textSoft;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isRisk ? NtIcons.warning : NtIcons.plugOff,
          size: 18,
          color: color,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NtText.label.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
