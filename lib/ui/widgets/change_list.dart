import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../providers/providers.dart';
import '../../services/scan_diff_service.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';

IconData iconForChange(ChangeKind kind) => switch (kind) {
  ChangeKind.appeared => NtIcons.plus,
  ChangeKind.disappeared => NtIcons.plugOff,
  ChangeKind.ipChanged => NtIcons.swap,
  ChangeKind.portsOpened => NtIcons.unlock,
  ChangeKind.portsClosed => NtIcons.lock,
};

/// Tek bir değişiklik satırı.
class ChangeRow extends StatelessWidget {
  const ChangeRow({super.key, required this.change});

  final DeviceChange change;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final isAlert = change.kind == ChangeKind.portsOpened;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            iconForChange(change.kind),
            size: 22,
            color: isAlert ? c.danger : c.text,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              change.summaryOf(t),
              style: NtText.body.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Son iki tarama arasındaki farkı özetler; dokununca açılır.
class ChangeBanner extends ConsumerStatefulWidget {
  const ChangeBanner({super.key});

  @override
  ConsumerState<ChangeBanner> createState() => _ChangeBannerState();
}

class _ChangeBannerState extends ConsumerState<ChangeBanner> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final diff = ref.watch(scanDiffProvider).value;
    if (diff == null || diff.isEmpty) return const SizedBox.shrink();

    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(
                  children: [
                    Icon(NtIcons.compare, color: c.text),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _headline(t, diff),
                            style: NtText.strong.copyWith(color: c.text),
                          ),
                          Text(
                            t.changesSubtitle(diff.changes.length),
                            style: NtText.small.copyWith(color: c.textSoft),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _open ? NtIcons.chevronUp : NtIcons.chevronDown,
                      color: c.text,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Column(
                children: [
                  for (final change in diff.changes) ChangeRow(change: change),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _headline(AppLocalizations t, ScanDiff diff) {
    final appeared = diff.appeared.length;
    final gone = diff.disappeared.length;
    if (appeared > 0 && gone > 0) return t.changesHeadlineBoth(appeared, gone);
    if (appeared > 0) return t.changesHeadlineNew(appeared);
    if (gone > 0) return t.changesHeadlineGone(gone);
    return t.changesHeadlineOther;
  }
}
