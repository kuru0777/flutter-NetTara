import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../models/scan_progress.dart';
import '../../providers/providers.dart';
import '../../providers/watch_provider.dart';
import '../../services/export_service.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/change_list.dart';
import '../widgets/device_detail.dart';
import '../widgets/device_list.dart';
import '../widgets/export_sheet.dart';
import '../widgets/network_map.dart';
import '../widgets/network_picker.dart';
import '../home_screen.dart';
import 'cameras_screen.dart';
import 'history_screen.dart';
import 'topology_screen.dart';

/// Ana ekran: ağda ne var, kim nerede.
class ScanScreen extends ConsumerWidget {
  const ScanScreen({super.key, required this.wide});

  /// Masaüstü düzeni: solda liste, sağda harita ve cihaz ayrıntısı.
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      wide ? const _WideScan() : const _PhoneScan();
}

class _PhoneScan extends ConsumerWidget {
  const _PhoneScan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));
    final hasResult = ref.watch(
      scannedDevicesProvider.select((d) => d.isNotEmpty),
    );
    final height = MediaQuery.sizeOf(context).height;

    return ColoredBox(
      // Gösterilecek liste yokken alt kısım da haritanın zemini kalsın.
      color: hasResult ? c.surface : c.field,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: AnnotatedRegion(
              value: fieldOverlayStyle,
              child: Container(
                color: c.field,
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 12,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 14, 0),
                      child: _PhoneHeader(hasResult: hasResult),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: hasResult || phase.isRunning
                          ? (height * 0.4).clamp(290.0, 380.0)
                          : (height * 0.54).clamp(250.0, 520.0),
                      child: _LiveMap(
                        onOpen: (device) => openDevicePage(context, device),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (phase.isRunning)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 20, 18),
                        child: SizedBox(
                          width: double.infinity,
                          child: _StopButton(),
                        ),
                      )
                    else if (!hasResult)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: _ModeChoice(),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (hasResult) const SliverToBoxAdapter(child: _SheetTop()),
          const SliverToBoxAdapter(child: _Messages()),
          if (hasResult) const SliverToBoxAdapter(child: CameraSummary()),
          if (hasResult) const SliverToBoxAdapter(child: _FreeAddresses()),
          ..._results(
            ref,
            onOpen: (device) => openDevicePage(context, device),
            wide: false,
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

/// Haritanın üstüne binen sayfanın yuvarlak kenarı.
class _SheetTop extends StatelessWidget {
  const _SheetTop();

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return ColoredBox(
      color: c.field,
      child: Container(
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Container(
          width: 40,
          height: 5,
          decoration: ShapeDecoration(
            color: c.line,
            shape: const StadiumBorder(),
          ),
        ),
      ),
    );
  }
}

/// Haritayı taramanın durumuna bağlar; tarama yokken ortasında düğme durur.
class _LiveMap extends ConsumerWidget {
  const _LiveMap({required this.onOpen});

  final ValueChanged<Device> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devices = ref.watch(scannedDevicesProvider);
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));
    final fraction = ref.watch(
      scanControllerProvider.select((p) => p.fraction),
    );
    final filter = ref.watch(deviceClassFilterProvider);
    final ready = devices.isEmpty && !phase.isRunning;

    final map = NetworkMap(
      devices: devices,
      gatewayIp: ref.watch(activeInterfaceProvider)?.probableGateway,
      progress: phase.isRunning ? fraction : null,
      selectedIp: ref.watch(selectedDeviceProvider)?.ip,
      highlight: filter,
      showRoot: !ready,
      onOpenDevice: onOpen,
      onOpenGroup: (type) => ref
          .read(deviceClassFilterProvider.notifier)
          .set(filter == type ? null : type),
    );
    if (!ready) return map;
    return Stack(
      fit: StackFit.expand,
      children: [
        map,
        const Center(child: _BigStartButton()),
      ],
    );
  }
}

/// En uzun boş aralık; dokununca adres paneli açılır.
class _FreeAddresses extends ConsumerWidget {
  const _FreeAddresses();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(addressPlanProvider);
    if (plan.blocks.isEmpty) return const SizedBox.shrink();
    final block = plan.blocks[plan.initialIndex];
    final run = block.longestFreeRun;
    if (run == null || block.hasPending) return const SizedBox.shrink();

    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Material(
        color: c.tint,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            ref.read(mapViewProvider.notifier).set(MapView.addresses);
            ref.read(navIndexProvider.notifier).set(NavTab.map);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    t.freeAddresses,
                    style: NtText.strong.copyWith(color: c.text),
                  ),
                ),
                Text(
                  '.${run.first} – .${run.last}',
                  style: NtText.number.copyWith(fontSize: 17, color: c.text),
                ),
                const SizedBox(width: 6),
                Icon(NtIcons.chevronRight, size: 20, color: c.textSoft),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Listeyi yalnızca gösterecek bir şey varken çizer.
List<Widget> _results(
  WidgetRef ref, {
  required ValueChanged<Device> onOpen,
  required bool wide,
  String? selectedKey,
}) {
  if (ref.watch(scannedDevicesProvider.select((d) => d.isEmpty))) {
    return const [];
  }
  return [
    const SliverToBoxAdapter(child: DeviceFilters()),
    DeviceSliverList(onOpen: onOpen, wide: wide, selectedKey: selectedKey),
  ];
}

class _WideScan extends ConsumerWidget {
  const _WideScan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final selected = ref.watch(selectedDeviceProvider);
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));
    final isEmpty = ref.watch(scannedDevicesProvider.select((d) => d.isEmpty));

    void open(Device device) => ref
        .read(selectedDeviceKeyProvider.notifier)
        .set(deviceSelectionKey(device));

    const sheet = BorderRadius.vertical(top: Radius.circular(28));
    return ColoredBox(
      color: c.field,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = (constraints.maxWidth * 0.46).clamp(400.0, 760.0);
          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(28, 16, 24, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: _Headline()),
                    SizedBox(width: 24),
                    SizedBox(width: 460, child: _WideActions()),
                  ],
                ),
              ),
              if (isEmpty && !phase.isRunning)
                Expanded(child: _WideReady(onOpen: open))
              else
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(width: 20),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: sheet,
                          child: ColoredBox(
                            color: c.surface,
                            child: CustomScrollView(
                              slivers: [
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 6),
                                ),
                                const SliverToBoxAdapter(child: _Messages()),
                                const SliverToBoxAdapter(
                                  child: CameraSummary(),
                                ),
                                const SliverToBoxAdapter(
                                  child: _FreeAddresses(),
                                ),
                                ..._results(
                                  ref,
                                  onOpen: open,
                                  wide: constraints.maxWidth - side > 760,
                                  selectedKey: selected == null
                                      ? null
                                      : deviceSelectionKey(selected),
                                ),
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 24),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: side,
                        child: Column(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  0,
                                  14,
                                  10,
                                ),
                                child: _LiveMap(onOpen: open),
                              ),
                            ),
                            if (selected != null)
                              Expanded(
                                flex: 6,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: sheet,
                                    child: ColoredBox(
                                      color: c.surface,
                                      child: DeviceDetailView(
                                        key: ValueKey(
                                          deviceSelectionKey(selected),
                                        ),
                                        device: selected,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Geniş pencerede liste yokken: harita büyür, yanında modlar anlatılır.
class _WideReady extends ConsumerWidget {
  const _WideReady({required this.onOpen});

  final ValueChanged<Device> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final t = AppLocalizations.of(context);
    final current = ref.watch(scanTypeProvider);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 0, 24),
            child: _LiveMap(onOpen: onOpen),
          ),
        ),
        SizedBox(
          width: 340,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 28, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final type in ScanType.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type.labelOf(t),
                          style: NtText.section.copyWith(
                            color: type == current ? c.accent : c.onField,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _hintOf(context, ref, type),
                          style: NtText.body.copyWith(
                            color: type == current ? c.onField : c.onFieldSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                const _Messages(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Telefonda en üst: büyük söz, taranan ağ, rapor ve tara düğmesi.
class _PhoneHeader extends ConsumerWidget {
  const _PhoneHeader({required this.hasResult});

  final bool hasResult;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));
    final done = hasResult && !phase.isRunning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: _Headline(showDetail: false)),
            if (ref.watch(_canExportProvider)) const _ReportButton(),
            if (done) ...[
              const SizedBox(width: 6),
              const _StartButton(compact: true),
            ],
          ],
        ),
        const _HeadlineDetail(),
        if (!phase.isRunning)
          Transform.translate(
            // Düğmenin iç boşluğu yazıyı başlıkla hizadan çıkarmasın.
            offset: const Offset(-6, 0),
            child: Row(
              children: [
                const Flexible(child: NetworkButton(short: true)),
                if (done) const _ModeMenu(),
              ],
            ),
          ),
      ],
    );
  }
}

final _canExportProvider = Provider<bool>((ref) {
  final progress = ref.watch(scanControllerProvider);
  return !progress.phase.isRunning && progress.devices.isNotEmpty;
});

class _ReportButton extends ConsumerWidget {
  const _ReportButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final t = AppLocalizations.of(context);
    return IconButton(
      tooltip: t.reportTitle,
      color: c.onField,
      icon: const Icon(NtIcons.share),
      onPressed: () {
        final config = ref.read(scanConfigProvider);
        showExportSheet(
          context,
          devices: ref.read(scannedDevicesProvider),
          info: ReportInfo(
            scanDate: DateTime.now(),
            scanType: ref.read(scanTypeProvider),
            networkLabel: networkLabelOf(config?.ranges ?? const []),
            ranges: [for (final r in config?.ranges ?? const []) r.label],
          ),
        );
      },
    );
  }
}

/// Ekranın büyük sözü ve altındaki tek açıklama.
(String, String?) _headlineOf(AppLocalizations t, WidgetRef ref) {
  final progress = ref.watch(scanControllerProvider);
  final config = ref.watch(scanConfigProvider);
  final stats = ref.watch(networkStatsProvider);
  final count = stats.totalDevices;

  return switch (progress.phase) {
    ScanPhase.failed => (t.failedHeadline, progress.error?.messageOf(t)),
    ScanPhase.cancelled when count == 0 => (t.stoppedHeadline, null),
    ScanPhase.cancelled => (t.scanHeadline(count), t.stoppedHint),
    ScanPhase.completed when count == 0 => (
      t.nothingFoundHeadline,
      t.nothingFoundHint,
    ),
    ScanPhase.idle when count == 0 && config == null => (
      t.noNetworkHeadline,
      t.noNetworkHint,
    ),
    ScanPhase.idle when count == 0 => (
      t.readyHeadline(config!.totalHosts),
      stats.lastScan == null
          ? null
          : t.lastScan(scanDateFormat.format(stats.lastScan!)),
    ),
    ScanPhase.idle ||
    ScanPhase.completed => (t.scanHeadline(count), _classSummary(t, stats)),
    _ => (t.scanningHeadline(progress.percent), _runningLine(t, progress)),
  };
}

class _Headline extends ConsumerWidget {
  const _Headline({this.showDetail = true});

  final bool showDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));
    final fraction = ref.watch(
      scanControllerProvider.select((p) => p.fraction),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          liveRegion: phase.isTerminal,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _headlineOf(t, ref).$1,
              maxLines: 1,
              style: NtText.headline.copyWith(color: c.fieldHeadline),
            ),
          ),
        ),
        if (phase.isRunning) ...[
          const SizedBox(height: 10),
          _Bar(fraction: fraction),
        ],
        if (showDetail) const _HeadlineDetail(),
      ],
    );
  }
}

class _HeadlineDetail extends ConsumerWidget {
  const _HeadlineDetail();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final detail = _headlineOf(AppLocalizations.of(context), ref).$2;
    if (detail == null || detail.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(detail, style: NtText.body.copyWith(color: c.onFieldSoft)),
    );
  }
}

/// "9 IP kamera, 2 switch, 1 router": önce kameracının işi.
String _classSummary(AppLocalizations t, NetworkStats stats) {
  final classes = stats.classCounts.keys.toList()
    ..sort((a, b) {
      if (a.isSurveillanceRelated != b.isSurveillanceRelated) {
        return a.isSurveillanceRelated ? -1 : 1;
      }
      return stats.countOf(b).compareTo(stats.countOf(a));
    });
  return classes
      .take(4)
      .map((k) => k.countedOf(t, stats.countOf(k)))
      .join(', ');
}

String _runningLine(AppLocalizations t, ScanProgress progress) {
  final remaining = progress.estimatedRemaining;
  return [
    progress.phase.labelOf(t),
    if (progress.phase == ScanPhase.discovering && progress.totalHosts > 0)
      t.progressDetail(progress.scannedHosts, progress.totalHosts),
    if (remaining != null && remaining.inSeconds > 0)
      t.remaining(shortDuration(t, remaining)),
  ].join(', ');
}

class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: c.cellSilent,
        borderRadius: BorderRadius.circular(99),
      ),
      alignment: Alignment.centerLeft,
      child: AnimatedFractionallySizedBox(
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 250),
        widthFactor: fraction.clamp(0.02, 1.0),
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.fieldAction,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}

/// Taramadan önce mod seçimi ve ne yaptığı.
class _ModeChoice extends ConsumerWidget {
  const _ModeChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    return Column(
      children: [
        const _ModePicker(),
        const SizedBox(height: 10),
        Text(
          _modeHint(context, ref),
          textAlign: TextAlign.center,
          style: NtText.small.copyWith(color: c.onFieldSoft),
        ),
      ],
    );
  }
}

String _modeHint(BuildContext context, WidgetRef ref) =>
    _hintOf(context, ref, ref.watch(scanTypeProvider));

String _hintOf(BuildContext context, WidgetRef ref, ScanType type) {
  final t = AppLocalizations.of(context);
  final common =
      ref.watch(settingsServiceProvider).value?.getScanCommonSubnets() ?? false;
  return switch (type) {
    ScanType.simple => t.modeSimpleHint,
    ScanType.advanced => common ? t.modeAdvancedHint : t.modeAdvancedHintOwn,
    ScanType.extreme => t.modeExtremeHint,
  };
}

class _WideActions extends ConsumerWidget {
  const _WideActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          children: [
            const Expanded(child: NetworkButton()),
            if (ref.watch(_canExportProvider)) const _ReportButton(),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: _modeHint(context, ref),
                child: const _ModePicker(),
              ),
            ),
            const SizedBox(width: 10),
            if (phase.isRunning) const _StopButton() else const _StartButton(),
          ],
        ),
      ],
    );
  }
}

class _ModePicker extends ConsumerWidget {
  const _ModePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final running = ref.watch(
      scanControllerProvider.select((p) => p.phase.isRunning),
    );
    return NtSegments<ScanType>(
      values: ScanType.values,
      selected: ref.watch(scanTypeProvider),
      labelOf: (type) => type.labelOf(t),
      onSelected: running ? null : ref.read(scanTypeProvider.notifier).set,
      onField: true,
    );
  }
}

/// Sonuç ekranında yer tutmayan mod seçimi.
class _ModeMenu extends ConsumerWidget {
  const _ModeMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final selected = ref.watch(scanTypeProvider);
    return PopupMenuButton<ScanType>(
      tooltip: t.reportMode,
      initialValue: selected,
      onSelected: ref.read(scanTypeProvider.notifier).set,
      itemBuilder: (_) => [
        for (final type in ScanType.values)
          PopupMenuItem(value: type, child: Text(type.labelOf(t))),
      ],
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selected.labelOf(t),
              style: NtText.small.copyWith(color: c.onFieldSoft),
            ),
            const SizedBox(width: 2),
            Icon(NtIcons.chevronDown, size: 18, color: c.onFieldSoft),
          ],
        ),
      ),
    );
  }
}

void _start(WidgetRef ref) {
  ref.read(selectedDeviceKeyProvider.notifier).set(null);
  clearDeviceFilters(ref);
  ref.read(scanControllerProvider.notifier).start();
}

class _StartButton extends ConsumerWidget {
  const _StartButton({this.compact = false});

  /// Telefonda sonuç varken yuvarlak, yalnız simge.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final hasResult = ref.watch(
      scannedDevicesProvider.select((d) => d.isNotEmpty),
    );
    if (compact) {
      return Tooltip(
        message: t.scanAgain,
        child: FilledButton(
          style: FilledButton.styleFrom(
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            fixedSize: const Size.square(58),
          ),
          onPressed: () => _start(ref),
          child: const Icon(NtIcons.scan, size: 30),
        ),
      );
    }
    return FilledButton.icon(
      onPressed: () => _start(ref),
      icon: Icon(hasResult ? NtIcons.refresh : NtIcons.scan, size: 22),
      label: Text(hasResult ? t.scanAgain : t.scanStart),
    );
  }
}

/// Boş haritanın ortasındaki büyük düğme.
class _BigStartButton extends ConsumerWidget {
  const _BigStartButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final tried = ref.watch(
      scanControllerProvider.select((p) => p.phase != ScanPhase.idle),
    );
    return FilledButton(
      style: FilledButton.styleFrom(
        shape: const CircleBorder(),
        padding: const EdgeInsets.all(16),
        fixedSize: const Size.square(152),
      ),
      onPressed: () => _start(ref),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(NtIcons.scan, size: 48),
          const SizedBox(height: 8),
          FittedBox(
            child: Text(
              tried ? t.scanAgain : t.scanStart,
              style: NtText.section.copyWith(color: NtColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _StopButton extends ConsumerWidget {
  const _StopButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: c.onField,
        foregroundColor: NtColors.ink,
      ),
      onPressed: ref.read(scanControllerProvider.notifier).cancel,
      icon: const Icon(NtIcons.stop, size: 22),
      label: Text(AppLocalizations.of(context).scanStop),
    );
  }
}

/// Liste üstündeki bildirimler: değişiklik, atlanan adım, platform kısıtı.
class _Messages extends ConsumerWidget {
  const _Messages();

  static final _clock = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final progress = ref.watch(scanControllerProvider);
    final limitation = ref.watch(platformCapabilitiesProvider).limitationOf(t);
    final showLimitation = ref.watch(showPlatformNoticeProvider);
    final watch = ref.watch(watchProvider);
    const margin = EdgeInsets.fromLTRB(16, 12, 16, 0);

    return Column(
      children: [
        for (final notice in progress.notices)
          NtNotice(
            icon: NtIcons.plugOff,
            body: notice.messageOf(t),
            tone: NtTone.warning,
            margin: margin,
          ),
        if (progress.phase == ScanPhase.completed)
          const Padding(padding: margin, child: ChangeBanner()),
        if (watch.nextRun case final next?)
          NtNotice(
            icon: NtIcons.repeat,
            body: t.watchNext(_clock.format(next)),
            margin: margin,
          ),
        if (limitation != null && showLimitation)
          NtNotice(
            icon: NtIcons.info,
            title: t.mobileLimitTitle,
            body: limitation,
            margin: margin,
            onClose: () =>
                ref.read(showPlatformNoticeProvider.notifier).set(false),
          ),
      ],
    );
  }
}
