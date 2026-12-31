import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/address_plan.dart';
import '../../models/device_model.dart';
import '../../models/scan_progress.dart';
import '../../providers/providers.dart';
import '../design/device_visuals.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';

/// Adres paneli: taranan bloğun 256 adresi, patch panel gibi dizili.
///
/// Dolu adres cihaz türünün renginde yanar ve son hanesini yazar. Tarama
/// sürerken kareler sırayla dolar; bitince bir kareye dokunmak "bu adres boş
/// mu, kim var" sorusunu yanıtlar.
class AddressPanel extends ConsumerStatefulWidget {
  const AddressPanel({
    super.key,
    required this.onOpenDevice,
    this.maxCellHeight = 22,
    this.plan,
  });

  /// Kayıtlı taramanın planı; null ise süren ya da son tarama gösterilir.
  final AddressPlan? plan;

  final ValueChanged<Device> onOpenDevice;

  /// Karelerin en fazla yüksekliği; panel ekranı tek başına doldururken büyür.
  final double maxCellHeight;

  @override
  ConsumerState<AddressPanel> createState() => _AddressPanelState();
}

class _AddressPanelState extends ConsumerState<AddressPanel> {
  /// Kullanıcının seçtiği blok; null ise cihaz bulunan ilk blok gösterilir.
  int? _blockBase;
  int? _octet;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final AddressPlan plan = widget.plan ?? ref.watch(addressPlanProvider);
    if (plan.blocks.isEmpty) return const SizedBox.shrink();

    final isRunning =
        widget.plan == null &&
        ref.watch(scanControllerProvider.select((p) => p.phase.isRunning));
    final chosen = plan.blocks.indexWhere((b) => b.base == _blockBase);
    final block = plan.blocks[chosen < 0 ? plan.initialIndex : chosen];
    final octet = _octet;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plan.blocks.length > 1) ...[
          _BlockPicker(
            blocks: plan.blocks,
            selected: block,
            onSelected: (b) => setState(() {
              _blockBase = b.base;
              _octet = null;
            }),
          ),
          const SizedBox(height: 10),
        ],
        Semantics(
          label: t.panelSemantics(block.label, block.takenCount),
          child: _PanelGrid(
            key: ValueKey(block.base),
            block: block,
            selected: octet,
            maxCellHeight: widget.maxCellHeight,
            onSelected: (value) => setState(() => _octet = value),
          ),
        ),
        const SizedBox(height: 8),
        _PanelCaption(
          block: block,
          octet: octet,
          isRunning: isRunning,
          onOpenDevice: widget.onOpenDevice,
        ),
      ],
    );
  }
}

/// Adres panelinin tek başına durduğu kart.
class AddressPanelCard extends StatelessWidget {
  const AddressPanelCard({super.key, required this.onOpenDevice, this.plan});

  final ValueChanged<Device> onOpenDevice;
  final AddressPlan? plan;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
      decoration: BoxDecoration(
        color: c.field,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.cellPending, width: 1.5),
      ),
      child: AddressPanel(
        onOpenDevice: onOpenDevice,
        maxCellHeight: 26,
        plan: plan,
      ),
    );
  }
}

class _BlockPicker extends StatelessWidget {
  const _BlockPicker({
    required this.blocks,
    required this.selected,
    required this.onSelected,
  });

  final List<AddressBlock> blocks;
  final AddressBlock selected;
  final ValueChanged<AddressBlock> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    // Dolu bloklar önce; boş bloklar da duruyor ki "orada kimse yok" görülsün.
    final ordered = [
      ...blocks.where((b) => b.takenCount > 0),
      ...blocks.where((b) => b.takenCount == 0),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ordered.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final block = ordered[index];
          final isSelected = block.base == selected.base;
          return Semantics(
            button: true,
            selected: isSelected,
            child: Material(
              color: isSelected ? c.onField : Colors.transparent,
              shape: StadiumBorder(
                side: BorderSide(
                  color: isSelected ? c.onField : c.mapLine,
                  width: 1.5,
                ),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelected(block),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    child: Text(
                      '${block.label}  ${block.takenCount}',
                      style: NtText.number.copyWith(
                        fontSize: 14,
                        color: isSelected ? c.field : c.onField,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PanelGrid extends StatefulWidget {
  const _PanelGrid({
    super.key,
    required this.block,
    required this.selected,
    required this.maxCellHeight,
    required this.onSelected,
  });

  final AddressBlock block;
  final int? selected;
  final double maxCellHeight;
  final ValueChanged<int> onSelected;

  @override
  State<_PanelGrid> createState() => _PanelGridState();
}

class _PanelGridState extends State<_PanelGrid>
    with SingleTickerProviderStateMixin {
  static const _columns = 16;
  static const _rows = 16;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );

  /// Son güncellemede yeni yanan kareler; yalnızca bunlar canlandırılır.
  var _fresh = const <int>{};

  @override
  void didUpdateWidget(_PanelGrid old) {
    super.didUpdateWidget(old);
    final before = old.block.devices.keys.toSet();
    final fresh = widget.block.devices.keys.toSet().difference(before);
    if (fresh.isEmpty) return;
    _fresh = fresh;
    if (MediaQuery.of(context).disableAnimations) {
      _pop.value = 1;
    } else {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gap = width < 420 ? 2.5 : 3.5;
        final cellWidth = (width - gap * (_columns - 1)) / _columns;
        final cellHeight = (cellWidth * 0.72).clamp(12.0, widget.maxCellHeight);
        final size = Size(width, _rows * cellHeight + (_rows - 1) * gap);

        void pick(Offset position) {
          final col = (position.dx / (cellWidth + gap)).floor();
          final row = (position.dy / (cellHeight + gap)).floor();
          widget.onSelected(
            row.clamp(0, _rows - 1) * _columns + col.clamp(0, _columns - 1),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => pick(d.localPosition),
          // Parmağı yatay sürüyerek de gezilir; dikey sürükleme sayfayı
          // kaydırmaya devam eder.
          onHorizontalDragUpdate: (d) => pick(d.localPosition),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: CustomPaint(
              size: size,
              painter: _PanelPainter(
                block: widget.block,
                selected: widget.selected,
                fresh: _fresh,
                pop: _pop,
                colors: c,
                cell: Size(cellWidth, cellHeight),
                gap: gap,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PanelPainter extends CustomPainter {
  _PanelPainter({
    required this.block,
    required this.selected,
    required this.fresh,
    required this.pop,
    required this.colors,
    required this.cell,
    required this.gap,
  }) : super(repaint: pop);

  final AddressBlock block;
  final int? selected;
  final Set<int> fresh;
  final Animation<double> pop;
  final NtColors colors;

  final Size cell;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(cell.height * 0.36);
    final silent = Paint()..color = colors.cellSilent;
    final pending = Paint()..color = colors.cellPending;
    final fontSize = math.min(cell.height * 0.66, cell.width * 0.42);

    for (var octet = 0; octet < 256; octet++) {
      final rect = Rect.fromLTWH(
        (octet % 16) * (cell.width + gap),
        (octet ~/ 16) * (cell.height + gap),
        cell.width,
        cell.height,
      );
      final device = block.devices[octet];

      if (device != null) {
        final scale = fresh.contains(octet)
            ? Curves.easeOutBack.transform(pop.value).clamp(0.0, 1.3)
            : 1.0;
        final box = Rect.fromCenter(
          center: rect.center,
          width: rect.width * scale,
          height: rect.height * scale,
        );
        final color = device.classification.shownClass.color;
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, radius),
          Paint()..color = color,
        );
        if (scale > 0.8) {
          final text = TextPainter(
            text: TextSpan(
              text: '$octet',
              style: NtText.number.copyWith(
                fontSize: fontSize,
                color: NtColors.ink,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          text.paint(
            canvas,
            rect.center - Offset(text.width / 2, text.height / 2),
          );
          text.dispose();
        }
      } else {
        switch (block.states[octet]) {
          case AddressState.silent:
            canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), silent);
          case AddressState.pending:
            canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), pending);
          case AddressState.network ||
              AddressState.broadcast ||
              AddressState.outside:
            // Cihaza verilemeyen adres: kare yok, küçük bir nokta.
            canvas.drawCircle(rect.center, 1.5, silent);
          case AddressState.taken:
            break;
        }
      }

      if (octet == selected) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(2.5), radius),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = colors.onField,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PanelPainter old) =>
      old.block != block ||
      old.selected != selected ||
      old.colors != colors ||
      old.cell != cell;
}

/// Panelin altındaki satır: seçili adresin durumu ya da boş aralık önerisi.
class _PanelCaption extends StatelessWidget {
  const _PanelCaption({
    required this.block,
    required this.octet,
    required this.isRunning,
    required this.onOpenDevice,
  });

  final AddressBlock block;
  final int? octet;
  final bool isRunning;
  final ValueChanged<Device> onOpenDevice;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final octet = this.octet;

    if (octet == null) {
      final run = block.longestFreeRun;
      final String text;
      if (isRunning || block.hasPending) {
        text = t.panelHint;
      } else if (run == null) {
        text = t.panelNoFree;
      } else {
        text = t.panelFreeRun('.${run.first}', '.${run.last}');
      }
      return _line(c, text);
    }

    final address = block.addressAt(octet);
    final device = block.devices[octet];
    if (device != null) {
      return InkWell(
        onTap: () => onOpenDevice(device),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$address  ',
                        style: NtText.number.copyWith(fontSize: 17),
                      ),
                      TextSpan(text: device.titleOf(t)),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NtText.strong.copyWith(color: c.onField),
                ),
              ),
              Icon(NtIcons.chevronRight, color: c.onField),
            ],
          ),
        ),
      );
    }

    final state = block.states[octet];
    final text = switch (state) {
      AddressState.network => t.panelReservedNetwork(address),
      AddressState.broadcast => t.panelReservedBroadcast(address),
      AddressState.silent => t.panelFree(address),
      _ => t.panelNotScanned(address),
    };
    return Row(
      children: [
        Expanded(child: _line(c, text)),
        if (state == AddressState.silent)
          IconButton(
            tooltip: t.copy,
            color: c.onField,
            icon: const Icon(NtIcons.copy),
            onPressed: () =>
                copyToClipboard(context, name: address, value: address),
          ),
      ],
    );
  }

  Widget _line(NtColors c, String text) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 44),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(text, style: NtText.body.copyWith(color: c.onField)),
    ),
  );
}
