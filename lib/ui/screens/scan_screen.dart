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
import '../design/nt_logo.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/address_panel.dart';
import '../widgets/change_list.dart';
import '../widgets/device_detail.dart';
import '../widgets/device_list.dart';
import '../widgets/export_sheet.dart';
import '../widgets/network_picker.dart';

/// Ana ekran: ağda ne var, hangi adres boş.
class ScanScreen extends ConsumerWidget {
  const ScanScreen({super.key, required this.wide});

  /// Masaüstü düzeni: solda liste, sağda adres paneli ve cihaz ayrıntısı.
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
    // Sonuç varken yer listeye kalsın: mod ve düğme büyük sözün yanına çıkar.
    final compact = hasResult && !phase.isRunning;
    void open(Device device) => openDevicePage(context, device);

    return ColoredBox(
      // Gösterilecek liste yokken alt kısım boş gri kalmasın.
      color: hasResult ? c.page : c.field,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: AnnotatedRegion(
              value: fieldOverlayStyle(context),
              child: Container(
                color: c.field,
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.paddingOf(context).top + 6,
                  16,
                  compact ? 2 : 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _TopRow(),
                    const SizedBox(height: 8),
                    if (compact)
                      const Row(
                        children: [
                          Expanded(child: _Headline(showDetail: false)),
                          SizedBox(width: 8),
                          _ModeMenu(),
                          SizedBox(width: 8),
                          _StartButton(compact: true),
                        ],
                      )
                    else
                      const _Headline(),
                    if (compact) const _HeadlineDetail(),
                    const SizedBox(height: 14),
                    AddressPanel(onOpenDevice: open),
                    if (!compact) const _ScanActions(),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: _Messages()),
          ..._results(ref, onOpen: open, wide: false),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

/// Listeyi yalnızca gösterecek bir şey varken çizer; yoksa sarı alandaki
/// büyük söz zaten durumu anlatıyor.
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = (constraints.maxWidth * 0.36).clamp(380.0, 520.0);
        return Column(
          children: [
            Container(
              color: c.field,
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 14),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: _Headline()),
                  SizedBox(width: 24),
                  SizedBox(width: 460, child: _WideActions()),
                ],
              ),
            ),
            if (isEmpty && !phase.isRunning)
              Expanded(child: _WideReady(onOpenDevice: open))
            else
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ColoredBox(
                        color: c.page,
                        child: CustomScrollView(
                          slivers: [
                            const SliverToBoxAdapter(child: _Messages()),
                            ..._results(
                              ref,
                              onOpen: open,
                              wide: constraints.maxWidth - side > 640,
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
                    SizedBox(
                      width: side,
                      child: Column(
                        children: [
                          Container(
                            color: c.field,
                            padding: const EdgeInsets.fromLTRB(20, 4, 24, 6),
                            child: AddressPanel(onOpenDevice: open),
                          ),
                          Expanded(
                            child: ColoredBox(
                              color: c.surface,
                              child: selected == null
                                  ? _PickDevice(
                                      visible: ref.watch(
                                        scannedDevicesProvider.select(
                                          (d) => d.isNotEmpty,
                                        ),
                                      ),
                                    )
                                  : DeviceDetailView(
                                      key: ValueKey(
                                        deviceSelectionKey(selected),
                                      ),
                                      device: selected,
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
    );
  }
}

/// Geniş pencerede liste yokken: adres paneli büyür, yanında modlar anlatılır.
class _WideReady extends ConsumerWidget {
  const _WideReady({required this.onOpenDevice});

  final ValueChanged<Device> onOpenDevice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final t = AppLocalizations.of(context);
    final current = ref.watch(scanTypeProvider);
    // Alttaki açıklama satırı, varsa ağ seçimi ve boşluklar için pay.
    final reserved =
        ref.watch(addressPlanProvider.select((p) => p.blocks.length > 1))
        ? 180
        : 130;
    return ColoredBox(
      color: c.field,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: AddressPanel(
                    onOpenDevice: onOpenDevice,
                    maxCellHeight: ((constraints.maxHeight - reserved) / 16)
                        .clamp(18.0, 40.0),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              SizedBox(
                width: 300,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final type in ScanType.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              type.labelOf(t),
                              style: NtText.section.copyWith(
                                color: type == current
                                    ? c.onField
                                    : c.onFieldSoft,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _hintOf(context, ref, type),
                              style: NtText.body.copyWith(
                                color: type == current
                                    ? c.onField
                                    : c.onFieldSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const _Messages(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickDevice extends StatelessWidget {
  const _PickDevice({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.expand();
    final c = NtColors.of(context);
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          AppLocalizations.of(context).selectDevice,
          style: NtText.body.copyWith(color: c.textSoft),
        ),
      ),
    );
  }
}

/// Telefonda en üst sıra: işaret, taranan ağ ve rapor düğmesi.
class _TopRow extends ConsumerWidget {
  const _TopRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        const NtLogo(size: 30),
        const SizedBox(width: 10),
        Expanded(child: NetworkButton(short: ref.watch(_canExportProvider))),
        if (ref.watch(_canExportProvider)) const _ReportButton(),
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
    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: c.onField),
      icon: const Icon(NtIcons.share),
      label: Text(t.reportTitle),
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
      null,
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
          const SizedBox(height: 8),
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
      height: 8,
      decoration: BoxDecoration(
        color: c.cellSilent,
        borderRadius: BorderRadius.circular(3),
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
            color: c.fieldHeadline,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

/// Telefondaki tarama düğmeleri.
class _ScanActions extends ConsumerWidget {
  const _ScanActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = NtColors.of(context);
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));

    if (phase.isRunning) {
      return const SizedBox(width: double.infinity, child: _StopButton());
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ModePicker(),
        const SizedBox(height: 8),
        Text(
          _modeHint(context, ref),
          style: NtText.small.copyWith(color: c.onFieldSoft),
        ),
        const SizedBox(height: 12),
        const SizedBox(width: double.infinity, child: _StartButton()),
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
        padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
        decoration: BoxDecoration(
          border: Border.all(color: c.onField, width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selected.labelOf(t),
              style: NtText.label.copyWith(fontSize: 15, color: c.onField),
            ),
            const SizedBox(width: 2),
            Icon(NtIcons.chevronDown, size: 20, color: c.onField),
          ],
        ),
      ),
    );
  }
}

ButtonStyle _fieldButtonStyle(BuildContext context) {
  final c = NtColors.of(context);
  return FilledButton.styleFrom(
    backgroundColor: c.fieldAction,
    foregroundColor: c.onFieldAction,
    minimumSize: const Size(56, 48),
    textStyle: NtText.strong.copyWith(fontSize: 18),
  );
}

class _StartButton extends ConsumerWidget {
  const _StartButton({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final hasResult = ref.watch(
      scannedDevicesProvider.select((d) => d.isNotEmpty),
    );
    void start() {
      ref.read(selectedDeviceKeyProvider.notifier).set(null);
      clearDeviceFilters(ref);
      ref.read(scanControllerProvider.notifier).start();
    }

    if (compact) {
      return Tooltip(
        message: t.scanAgain,
        child: FilledButton(
          style: _fieldButtonStyle(context),
          onPressed: start,
          child: const Icon(NtIcons.refresh, size: 26),
        ),
      );
    }
    return FilledButton.icon(
      style: _fieldButtonStyle(context),
      onPressed: start,
      icon: Icon(hasResult ? NtIcons.refresh : NtIcons.scan, size: 24),
      label: Text(hasResult ? t.scanAgain : t.scanStart),
    );
  }
}

class _StopButton extends ConsumerWidget {
  const _StopButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => FilledButton.icon(
    style: _fieldButtonStyle(context),
    onPressed: ref.read(scanControllerProvider.notifier).cancel,
    icon: const Icon(NtIcons.stop, size: 24),
    label: Text(AppLocalizations.of(context).scanStop),
  );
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
