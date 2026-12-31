import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_model.dart';
import '../../models/guide.dart';
import '../../providers/providers.dart';
import '../../services/export_service.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../home_screen.dart';
import '../screens/poe_calculator_screen.dart';
import 'export_sheet.dart';
import 'network_picker.dart';

/// Kılavuzun tek adımı: işaret kutusu, başlık, açılınca ayrıntı.
class GuideStepTile extends ConsumerStatefulWidget {
  const GuideStepTile({super.key, required this.step, this.forceOpen = false});

  final GuideStep step;
  final bool forceOpen;

  @override
  ConsumerState<GuideStepTile> createState() => _GuideStepTileState();
}

class _GuideStepTileState extends ConsumerState<GuideStepTile> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final step = widget.step;
    final done = ref.watch(
      completedStepsProvider.select((s) => s.contains(step.id)),
    );
    final open = _open || widget.forceOpen;
    final action = step.action;

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                checked: done,
                label: t.guideMarkDone,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () =>
                      ref.read(completedStepsProvider.notifier).toggle(step.id),
                  child: SizedBox.square(
                    dimension: 52,
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: done ? c.good : null,
                          border: Border.all(
                            color: done ? c.good : c.textSoft,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: done
                            ? Icon(NtIcons.check, size: 20, color: c.surface)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: open,
                  child: InkWell(
                    onTap: () => setState(() => _open = !_open),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 14, 0, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              step.title,
                              style: NtText.strong.copyWith(
                                color: done ? c.textSoft : c.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            open ? NtIcons.chevronUp : NtIcons.chevronDown,
                            color: c.textSoft,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 0, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final paragraph in step.body.split('\n\n'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        paragraph,
                        style: NtText.body.copyWith(color: c.text),
                      ),
                    ),
                  if (step.expectedResult case final text?)
                    _Note(
                      icon: NtIcons.checkCircle,
                      color: c.good,
                      title: t.guideExpected,
                      text: text,
                    ),
                  if (step.onFailure case final text?)
                    _Note(
                      icon: NtIcons.warning,
                      color: c.danger,
                      title: t.guideFailure,
                      text: text,
                    ),
                  if (step.tip case final text?)
                    _Note(
                      icon: NtIcons.bulb,
                      color: c.text,
                      title: t.guideTip,
                      text: text,
                    ),
                  if (action != null && action.type != GuideActionType.none)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: FilledButton.icon(
                        icon: Icon(_iconFor(action.type)),
                        label: Text(action.label),
                        onPressed: () => _run(action),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static IconData _iconFor(GuideActionType type) => switch (type) {
    GuideActionType.startScan => NtIcons.scan,
    GuideActionType.openSettings => NtIcons.settings,
    GuideActionType.exportReport => NtIcons.share,
    GuideActionType.addDefaultCameraRanges => NtIcons.listAdd,
    GuideActionType.openPoeCalculator => NtIcons.bolt,
    GuideActionType.none => NtIcons.info,
  };

  Future<void> _run(GuideAction action) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);

    /// Kılavuz bir cihazın üstünde açılmış olabilir; bölüm kabukta değişir.
    void goTo(int tab) {
      ref.read(navIndexProvider.notifier).set(tab);
      navigator.popUntil((route) => route.isFirst);
    }

    switch (action.type) {
      case GuideActionType.startScan:
        ref
            .read(scanTypeProvider.notifier)
            .set(
              ScanType.values.firstWhere(
                (type) => type.name == action.value,
                orElse: () => ScanType.simple,
              ),
            );
        ref.read(scanControllerProvider.notifier).start();
        goTo(NavTab.scan);

      case GuideActionType.openSettings:
        goTo(NavTab.settings);

      case GuideActionType.exportReport:
        final devices = ref.read(scannedDevicesProvider);
        if (devices.isEmpty) {
          messenger.showSnackBar(SnackBar(content: Text(t.guideScanFirst)));
          return;
        }
        final ranges = ref.read(scanConfigProvider)?.ranges ?? const [];
        await showExportSheet(
          context,
          devices: devices,
          info: ReportInfo(
            scanDate: DateTime.now(),
            scanType: ref.read(scanTypeProvider),
            networkLabel: networkLabelOf(ranges),
            ranges: [for (final range in ranges) range.label],
          ),
        );

      case GuideActionType.addDefaultCameraRanges:
        await _addRanges(action.value ?? '', messenger, t);

      case GuideActionType.openPoeCalculator:
        await navigator.push(
          MaterialPageRoute<void>(builder: (_) => const PoeCalculatorScreen()),
        );

      case GuideActionType.none:
        break;
    }
  }

  /// Fabrika ayarı aralıklarını özel aralık listesine ekler.
  Future<void> _addRanges(
    String value,
    ScaffoldMessengerState messenger,
    AppLocalizations t,
  ) async {
    final settings = ref.read(settingsServiceProvider).value;
    if (settings == null) return;

    final existing = settings.getCustomRanges();
    final added = [
      for (final part in value.split(','))
        if (part.trim() case final range
            when range.isNotEmpty && !existing.contains(range))
          range,
    ];
    if (added.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(t.guideRangesExist)));
      return;
    }

    await settings.setCustomRanges([...existing, ...added]);
    ref.invalidate(scanConfigProvider);
    messenger.showSnackBar(
      SnackBar(
        content: Text(t.guideRangesAdded(added.length)),
        duration: const Duration(seconds: 5),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$title: ', style: NtText.strong),
                  TextSpan(text: text),
                ],
              ),
              style: NtText.body.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}
