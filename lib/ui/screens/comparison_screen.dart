import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/scan_history_model.dart';
import '../../providers/providers.dart';
import '../../services/scan_diff_service.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../widgets/change_list.dart';
import 'history_screen.dart';

/// Kayıtlı iki taramanın farkı.
class ComparisonScreen extends ConsumerStatefulWidget {
  const ComparisonScreen({super.key});

  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen> {
  /// Seçilen kayıtlar; null ise son iki tarama.
  int? _aId;
  int? _bId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scans =
        ref.watch(scanHistoryProvider).value ?? const <ScanHistoryEntry>[];

    if (scans.length < 2) {
      return Scaffold(
        body: NtPage(
          header: NtHeader(title: t.compareTitle, showBack: true),
          children: [
            NtEmpty(
              icon: NtIcons.compare,
              title: t.compareNeedTwo,
              body: t.compareNeedTwoHint(scans.length),
            ),
          ],
        ),
      );
    }

    final a = scans.firstWhere((s) => s.id == _aId, orElse: () => scans[1]);
    final b = scans.firstWhere((s) => s.id == _bId, orElse: () => scans[0]);
    // Seçim sırası ne olursa olsun fark eskiden yeniye okunur.
    final aIsOlder = !a.scanDate.isAfter(b.scanDate);
    final diff = ref
        .watch(scanDiffServiceProvider)
        .compareScans(older: aIsOlder ? a : b, newer: aIsOlder ? b : a);

    return Scaffold(
      body: NtPage(
        header: NtHeader(
          title: t.compareTitle,
          showBack: true,
          child: Row(
            children: [
              Expanded(
                child: _ScanPicker(
                  name: t.compareScanA,
                  scans: scans,
                  selected: a,
                  onSelected: (s) => setState(() => _aId = s.id),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ScanPicker(
                  name: t.compareScanB,
                  scans: scans,
                  selected: b,
                  onSelected: (s) => setState(() => _bId = s.id),
                ),
              ),
            ],
          ),
        ),
        children: [
          if (a.id == b.id)
            NtNotice(
              icon: NtIcons.info,
              body: t.compareSame,
              margin: const EdgeInsets.all(16),
            )
          else if (diff.isEmpty)
            NtEmpty(icon: NtIcons.checkCircle, title: t.compareNoChange)
          else ...[
            _group(t.compareNew, diff.appeared),
            _group(t.compareGone, diff.disappeared),
            _group(t.compareIp, diff.ipChanges),
            _group(t.compareOpened, diff.portsOpened),
            _group(t.compareClosed, diff.portsClosed),
          ],
        ],
      ),
    );
  }

  Widget _group(String title, List<DeviceChange> changes) => changes.isEmpty
      ? const SizedBox.shrink()
      : NtBand(
          title: '$title (${changes.length})',
          children: [for (final change in changes) ChangeRow(change: change)],
        );
}

class _ScanPicker extends StatelessWidget {
  const _ScanPicker({
    required this.name,
    required this.scans,
    required this.selected,
    required this.onSelected,
  });

  final String name;
  final List<ScanHistoryEntry> scans;
  final ScanHistoryEntry selected;
  final ValueChanged<ScanHistoryEntry> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return PopupMenuButton<ScanHistoryEntry>(
      tooltip: name,
      initialValue: selected,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final scan in scans)
          PopupMenuItem(
            value: scan,
            child: Text(
              '${scanDateFormat.format(scan.scanDate)}, '
              '${t.scanHeadline(scan.deviceCount)}',
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          border: Border.all(color: c.onField, width: 1.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: NtText.small.copyWith(color: c.onFieldSoft),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      scanDateFormat.format(selected.scanDate),
                      style: NtText.strong.copyWith(color: c.onField),
                    ),
                  ),
                ],
              ),
            ),
            Icon(NtIcons.chevronDown, size: 20, color: c.onField),
          ],
        ),
      ),
    );
  }
}
