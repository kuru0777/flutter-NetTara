import 'package:flutter/material.dart';

import '../../models/poe_calculator.dart';
import '../common/app_colors.dart';
import '../common/common_widgets.dart';

/// PoE bütçe hesaplayıcı ekranı.
///
/// Kamera kılavuzu "switch PoE bütçesi kamera yüküne yetmeli" diyordu ama
/// hesabı kullanıcıya bırakıyordu. Bu ekran onu sayısal hale getirir.
class PoeCalculatorScreen extends StatefulWidget {
  const PoeCalculatorScreen({super.key});

  @override
  State<PoeCalculatorScreen> createState() => _PoeCalculatorScreenState();
}

class _PoeCalculatorScreenState extends State<PoeCalculatorScreen> {
  static const _calculator = PoeCalculator();

  // Her kamera tipi için adet.
  final _counts = <String, int>{
    for (final preset in PoePresets.cameraTypes) preset.label: 0,
  };

  double _switchBudget = 65; // Tipik 8-port PoE switch.

  List<PoeLoad> get _loads =>
      [
        for (final preset in PoePresets.cameraTypes)
          preset.copyWith(count: _counts[preset.label]),
      ].where((l) => l.count > 0).toList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final result = _calculator.calculate(
      loads: _loads,
      switchBudgetWatts: _switchBudget,
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CommonWidgets.modernAppBar(
        title: 'PoE Bütçe Hesaplayıcı',
        isDark: isDark,
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.backgroundGradient(isDark),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _ResultCard(result: result, isDark: isDark),
              const SizedBox(height: 20),

              _SectionLabel('Kameralar', isDark),
              const SizedBox(height: 8),
              for (final preset in PoePresets.cameraTypes)
                _CameraCounter(
                  preset: preset,
                  count: _counts[preset.label]!,
                  isDark: isDark,
                  onChanged:
                      (value) => setState(() => _counts[preset.label] = value),
                ),

              const SizedBox(height: 20),
              _SectionLabel('Switch PoE Bütçesi', isDark),
              const SizedBox(height: 8),
              _BudgetSelector(
                value: _switchBudget,
                isDark: isDark,
                onChanged: (value) => setState(() => _switchBudget = value),
              ),

              const SizedBox(height: 20),
              _InfoNote(isDark: isDark),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.isDark});

  final PoeBudgetResult result;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final color = switch (result.status) {
      PoeBudgetStatus.ok => AppColors.emerald,
      PoeBudgetStatus.tight => AppColors.amber,
      PoeBudgetStatus.overBudget => AppColors.red,
    };

    final icon = switch (result.status) {
      PoeBudgetStatus.ok => Icons.check_circle_rounded,
      PoeBudgetStatus.tight => Icons.warning_amber_rounded,
      PoeBudgetStatus.overBudget => Icons.error_rounded,
    };

    final noLoad = result.totalLoadWatts == 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  noLoad ? 'Kamera ekleyin' : result.status.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MetricRow(
            label: 'Toplam kamera yükü',
            value: '${result.totalLoadWatts.toStringAsFixed(1)} W',
            isDark: isDark,
          ),
          _MetricRow(
            label: 'Switch bütçesi',
            value: '${result.switchBudgetWatts.toStringAsFixed(0)} W',
            isDark: isDark,
          ),
          _MetricRow(
            label: 'Güvenli sınır (%80)',
            value: '${result.usableBudgetWatts.toStringAsFixed(1)} W',
            isDark: isDark,
          ),
          _MetricRow(
            label: 'Kalan',
            value: '${result.remainingWatts.toStringAsFixed(1)} W',
            isDark: isDark,
            emphasize: true,
            valueColor: result.remainingWatts < 0 ? AppColors.red : null,
          ),
          if (!noLoad) ...[
            const SizedBox(height: 12),
            Text(
              result.status.advice,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: isDark ? AppColors.slate400 : AppColors.slate700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    required this.isDark,
    this.emphasize = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isDark;
  final bool emphasize;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: emphasize ? 15 : 13,
              fontWeight: emphasize ? FontWeight.bold : FontWeight.w600,
              color: valueColor ?? (isDark ? Colors.white : AppColors.slate900),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraCounter extends StatelessWidget {
  const _CameraCounter({
    required this.preset,
    required this.count,
    required this.isDark,
    required this.onChanged,
  });

  final PoeLoad preset;
  final int count;
  final bool isDark;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.slate400.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  preset.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
                Text(
                  '~${preset.wattsEach.toStringAsFixed(0)} W / adet',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
              ],
            ),
          ),
          _StepperButton(
            icon: Icons.remove_rounded,
            onTap: count > 0 ? () => onChanged(count - 1) : null,
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add_rounded,
            onTap: count < 99 ? () => onChanged(count + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color:
              enabled
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? AppColors.primary : AppColors.slate400,
        ),
      ),
    );
  }
}

class _BudgetSelector extends StatelessWidget {
  const _BudgetSelector({
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  final double value;
  final bool isDark;
  final ValueChanged<double> onChanged;

  // Piyasada yaygın PoE switch bütçeleri.
  static const _presets = [30.0, 65.0, 120.0, 250.0, 370.0];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in _presets)
              ChoiceChip(
                selected: value == preset,
                onSelected: (_) => onChanged(preset),
                label: Text('${preset.toStringAsFixed(0)} W'),
                labelStyle: const TextStyle(fontSize: 12),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value.clamp(15, 500),
                min: 15,
                max: 500,
                divisions: 97,
                label: '${value.toStringAsFixed(0)} W',
                onChanged: onChanged,
              ),
            ),
            SizedBox(
              width: 60,
              child: Text(
                '${value.toStringAsFixed(0)} W',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, this.isDark);

  final String text;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: isDark ? AppColors.slate400 : AppColors.slate600,
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Güç değerleri tipik tahminlerdir; kesin tüketim üreticinin '
              'veri sayfasında yazar. Hesaplayıcı bütçenin en fazla %80\'ini '
              'kullanmanızı önerir — açılış akımı ve kablo kaybı için pay bırakır.',
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: isDark ? AppColors.slate400 : AppColors.slate700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
