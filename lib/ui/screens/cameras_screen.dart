import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/camera_report.dart';
import '../../models/device_class.dart';
import '../../models/scan_progress.dart';
import '../../providers/providers.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/device_detail.dart';
import '../widgets/device_list.dart';
import 'camera_address_screen.dart';
import 'history_screen.dart';

void openCameras(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const CamerasScreen()));

/// Bütün kameralar: hangisi kayıp, hangisi yanlış ağda, hangisi yerinde.
class CamerasScreen extends ConsumerWidget {
  const CamerasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final report = ref.watch(cameraReportProvider);
    return Scaffold(
      body: NtPage(
        header: NtHeader(
          title: t.camerasTitle,
          showBack: true,
          child: report == null
              ? null
              : Text(
                  t.lastScan(scanDateFormat.format(report.scanDate)),
                  style: NtText.body.copyWith(
                    color: NtColors.of(context).onFieldSoft,
                  ),
                ),
        ),
        children: [
          if (report == null || report.cameras.isEmpty)
            NtEmpty(
              icon: NtIcons.camera,
              title: report == null ? t.camerasNoScan : t.camerasNone,
            )
          else ...[
            for (final state in CameraState.values)
              _Group(state: state, cameras: report.of(state)),
            if (!report.hasEarlierScan)
              NtNotice(
                icon: NtIcons.info,
                body: t.camerasFirstScan,
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              ),
          ],
          NtBand(
            title: t.camerasTipsTitle,
            children: [
              _Tip(icon: NtIcons.bolt, text: t.camerasTipPower),
              _Tip(icon: NtIcons.networkSwitch, text: t.camerasTipSameSwitch),
              _Tip(icon: NtIcons.plug, text: t.camerasTipDirect),
            ],
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.state, required this.cameras});

  final CameraState state;
  final List<CameraStatus> cameras;

  @override
  Widget build(BuildContext context) {
    if (cameras.isEmpty) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    // Beş kamera aynı durumdaysa ne yapılacağı bir kez yazılır.
    final said = <String>{};
    return NtBand(
      padding: const EdgeInsets.only(top: 18),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Semantics(
            header: true,
            child: Text(
              '${state.groupOf(t)} (${cameras.length})',
              style: NtText.section.copyWith(color: c.text),
            ),
          ),
        ),
        for (final camera in cameras)
          _CameraRow(
            camera: camera,
            hints: camera.hintsOf(t).where(said.add).toList(),
            divider: camera != cameras.last,
          ),
      ],
    );
  }
}

class _CameraRow extends ConsumerWidget {
  const _CameraRow({
    required this.camera,
    required this.hints,
    required this.divider,
  });

  final CameraStatus camera;
  final List<String> hints;
  final bool divider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final device = camera.device;
    final missing = camera.state == CameraState.missing;
    final showMac = camera.sharedWith.isNotEmpty && device.mac.isNotEmpty;
    final needsAddress =
        canChangeAddress(device) &&
        camera.sharedWith.isEmpty &&
        camera.state == CameraState.wrongNetwork;
    final plain = hints.isEmpty && !showMac && !missing && !needsAddress;
    final row = DeviceRow(
      // Durumu başlık söylüyor; satırda yinelenmesin.
      device: device.copyWith(isOnline: true),
      showAddress: missing || camera.state == CameraState.wrongNetwork,
      divider: plain && divider,
      onTap: () => openDevicePage(context, device, readOnly: missing),
    );
    if (plain) return row;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: divider ? Border(bottom: BorderSide(color: c.line)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row,
          Padding(
            padding: const EdgeInsets.fromLTRB(78, 0, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                if (showMac)
                  Text(
                    device.mac.toUpperCase(),
                    style: NtText.small.copyWith(color: c.textSoft),
                  ),
                for (final hint in hints)
                  Text(hint, style: NtText.body.copyWith(color: c.text)),
              ],
            ),
          ),
          if (missing || needsAddress)
            Padding(
              padding: const EdgeInsets.fromLTRB(66, 0, 18, 8),
              child: TextButton.icon(
                icon: Icon(missing ? NtIcons.close : NtIcons.swap, size: 20),
                label: Text(missing ? t.cameraRemove : t.changeAddress),
                onPressed: () => missing
                    ? _remove(context, ref)
                    : openChangeAddress(context, device),
              ),
            ),
        ],
      ),
    );
  }

  /// Sökülen ya da değiştirilen kamera her taramada kayıp görünmesin.
  void _remove(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Satır listeden çıkınca ref geçersiz olur; denetleyici önden alınır.
    final removed = ref.read(removedCamerasProvider.notifier);
    final key = camera.key;
    removed.set(key, camera.lastSeen);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(t.cameraRemoved(camera.device.titleOf(t))),
          action: SnackBarAction(
            label: t.undo,
            onPressed: () => removed.set(key, null),
          ),
        ),
      );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: c.textSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: NtText.body.copyWith(color: c.text)),
          ),
        ],
      ),
    );
  }
}

/// Ana ekrandaki satır: dikkat isteyen varsa o, yoksa hepsinin yerinde
/// olduğu yazar. Kamerası olmayan ağda görünmez.
class CameraSummary extends ConsumerWidget {
  const CameraSummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final running = ref.watch(
      scanControllerProvider.select((p) => p.phase.isRunning),
    );
    final report = ref.watch(cameraReportProvider);
    if (running || report == null || report.cameras.isEmpty) {
      return const SizedBox.shrink();
    }

    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final problems = [
      for (final state in CameraState.values)
        if (state.needsAttention)
          if (report.of(state).length case final n when n > 0)
            state.countedOf(t, n),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Material(
        color: c.tint,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openCameras(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
            child: Row(
              children: [
                Icon(
                  problems.isEmpty ? NtIcons.camera : NtIcons.warning,
                  size: 24,
                  color: problems.isEmpty
                      ? Color(DeviceClass.ipCamera.argb)
                      : c.danger,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.camerasTitle,
                        style: NtText.strong.copyWith(color: c.text),
                      ),
                      Text(
                        problems.isEmpty
                            ? t.camerasAllOk(report.cameras.length)
                            : problems.join(', '),
                        style: NtText.small.copyWith(
                          color: problems.isEmpty ? c.textSoft : c.text,
                        ),
                      ),
                    ],
                  ),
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
