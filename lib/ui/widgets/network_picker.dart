import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../providers/providers.dart';
import '../../services/network_interface_service.dart';
import '../../utils/ip_utils.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';

/// Taranan aralıkların kısa adı: "192.168.1.0/24" ya da "192.168.1.0/24 +12".
String? networkLabelOf(List<CidrRange> ranges) => switch (ranges) {
  [] => null,
  [final only] => only.label,
  [final first, ...final rest] => '${first.label} +${rest.length}',
};

/// Haritanın üstünde taranan ağı gösterir; dokununca ağ seçilir.
class NetworkButton extends ConsumerWidget {
  const NetworkButton({super.key, this.short = false});

  /// Yer darken bağlantının adı yazılmaz, yalnız aralık.
  final bool short;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final config = ref.watch(scanConfigProvider);
    final iface = ref.watch(activeInterfaceProvider);
    final custom =
        ref.watch(settingsServiceProvider).value?.getCustomRanges() ??
        const <String>[];
    final label = networkLabelOf(config?.ranges ?? const []);

    final String text;
    if (label == null) {
      text = t.networkAuto;
    } else if (short || custom.isNotEmpty || iface == null) {
      text = label;
    } else {
      text = '${iface.name}  $label';
    }

    return Align(
      alignment: Alignment.centerLeft,
      // Dar yerde yanına tarama modu gelir, satırı doldurmasın.
      widthFactor: short ? 1 : null,
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: c.onField,
          padding: const EdgeInsets.symmetric(horizontal: 6),
        ),
        onPressed: () => showNetworkPicker(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: short
                    ? NtText.small.copyWith(color: c.onFieldSoft)
                    : NtText.strong.copyWith(color: c.onField),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              NtIcons.chevronDown,
              size: 18,
              color: short ? c.onFieldSoft : c.onField,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showNetworkPicker(BuildContext context) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => const SafeArea(child: _NetworkSheet()),
);

class _NetworkSheet extends ConsumerWidget {
  const _NetworkSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final interfaces = ref.watch(networkInterfacesProvider);
    final active = ref.watch(activeInterfaceProvider);
    final custom =
        ref.watch(settingsServiceProvider).value?.getCustomRanges() ??
        const <String>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t.chooseNetwork, style: NtText.title.copyWith(color: c.text)),
          const SizedBox(height: 12),
          if (custom.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '${t.customRanges(custom.length)}: ${custom.join(', ')}',
                style: NtText.body.copyWith(color: c.textSoft),
              ),
            ),
          ...interfaces.when(
            loading: () => const [LinearProgressIndicator()],
            error: (e, _) => [Text(t.settingsInterfaceFailed('$e'))],
            data: (list) => list.isEmpty
                ? [
                    Text(
                      t.settingsInterfaceNone,
                      style: NtText.body.copyWith(color: c.textSoft),
                    ),
                  ]
                : [
                    for (final iface in list)
                      NetworkOption(
                        iface: iface,
                        selected: iface == active,
                        onTap: () {
                          selectInterface(ref, iface);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
          ),
        ],
      ),
    );
  }
}

void selectInterface(WidgetRef ref, LocalNetworkInterface iface) {
  ref.read(selectedInterfaceProvider.notifier).set(iface);
  ref.read(settingsServiceProvider).value?.setSelectedInterface(iface.name);
}

/// Seçilebilir tek bir ağ bağlantısı.
class NetworkOption extends StatelessWidget {
  const NetworkOption({
    super.key,
    required this.iface,
    required this.selected,
    required this.onTap,
  });

  final LocalNetworkInterface iface;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      iface.cidr,
                      style: NtText.number.copyWith(
                        fontSize: 22,
                        color: c.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      iface.isVirtual
                          ? '${iface.name} (${t.networkVirtual})'
                          : iface.name,
                      style: NtText.small.copyWith(color: c.textSoft),
                    ),
                  ],
                ),
              ),
              if (selected) Icon(NtIcons.checkCircle, color: c.text, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}
