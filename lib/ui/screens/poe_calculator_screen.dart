import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/poe_calculator.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';

/// Switch'in PoE gücü kameralara yeter mi?
class PoeCalculatorScreen extends StatefulWidget {
  const PoeCalculatorScreen({super.key});

  @override
  State<PoeCalculatorScreen> createState() => _PoeCalculatorScreenState();
}

class _PoeCalculatorScreenState extends State<PoeCalculatorScreen> {
  static const _calculator = PoeCalculator();

  /// Sık görülen switch bütçeleri (W).
  static const _budgets = [60, 65, 120, 150, 250, 370, 740];

  final _counts = {for (final camera in PoeCamera.values) camera: 0};
  var _budget = 65;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final result = _calculator.calculate(
      loads: [
        for (final MapEntry(key: camera, value: count) in _counts.entries)
          PoeLoad(camera: camera, count: count),
      ],
      switchBudgetWatts: _budget.toDouble(),
    );
    final empty = result.totalLoadWatts == 0;
    final status = result.status;

    return Scaffold(
      body: NtPage(
        header: NtHeader(
          title: t.poeTitle,
          showBack: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                empty
                    ? t.poeAddCameras
                    : '${_watts(result.totalLoadWatts)} / $_budget W',
                style: NtText.headline.copyWith(color: c.fieldHeadline),
              ),
              const SizedBox(height: 10),
              _LoadBar(result: result),
              const SizedBox(height: 10),
            ],
          ),
        ),
        children: [
          if (!empty)
            NtNotice(
              icon: status == PoeBudgetStatus.ok
                  ? NtIcons.checkCircle
                  : NtIcons.warning,
              title: status.labelOf(t),
              body: status.adviceOf(t),
              tone: switch (status) {
                PoeBudgetStatus.ok => NtTone.good,
                PoeBudgetStatus.tight => NtTone.warning,
                PoeBudgetStatus.overBudget => NtTone.danger,
              },
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            )
          else
            const SizedBox(height: 10),
          NtBand(
            title: t.poeCameras,
            children: [
              for (final camera in PoeCamera.values)
                _Counter(
                  camera: camera,
                  count: _counts[camera]!,
                  onChanged: (v) => setState(() => _counts[camera] = v),
                ),
            ],
          ),
          NtBand(
            title: t.poeSwitchBudget,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final budget in _budgets)
                    NtChip(
                      label: '$budget W',
                      selected: _budget == budget,
                      onTap: () => setState(() => _budget = budget),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              NtField(
                name: t.poeSafeLimit,
                value: '${_watts(result.usableBudgetWatts)} W',
              ),
              NtField(
                name: t.poeRemaining,
                value: '${_watts(result.remainingWatts)} W',
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text(
              t.poeNote,
              style: NtText.small.copyWith(color: c.textSoft),
            ),
          ),
        ],
      ),
    );
  }

  static String _watts(double value) => value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
}

/// Bütçenin doluluğu; çizgi %80 güvenli sınırı gösterir.
class _LoadBar extends StatelessWidget {
  const _LoadBar({required this.result});

  final PoeBudgetResult result;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final fraction = result.totalLoadWatts / result.switchBudgetWatts;
    return ExcludeSemantics(
      child: SizedBox(
        height: 18,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.cellSilent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: constraints.maxWidth * fraction.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.fieldHeadline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                left: constraints.maxWidth * result.headroomFactor - 1.5,
                top: 0,
                bottom: 0,
                width: 3,
                child: ColoredBox(
                  color: fraction > result.headroomFactor ? c.field : c.onField,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.camera,
    required this.count,
    required this.onChanged,
  });

  final PoeCamera camera;
  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  camera.labelOf(t),
                  style: NtText.strong.copyWith(color: c.text),
                ),
                Text(
                  t.poeEach(camera.watts.round()),
                  style: NtText.small.copyWith(color: c.textSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: t.decrease,
            icon: const Icon(NtIcons.minus),
            onPressed: count == 0 ? null : () => onChanged(count - 1),
          ),
          SizedBox(
            width: 48,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: NtText.number.copyWith(fontSize: 26, color: c.text),
            ),
          ),
          IconButton.outlined(
            tooltip: t.increase,
            icon: const Icon(NtIcons.plus),
            onPressed: count >= 99 ? null : () => onChanged(count + 1),
          ),
        ],
      ),
    );
  }
}
