import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/device_model.dart';
import '../../../models/guide.dart';
import '../../../providers/providers.dart';
import '../../common/app_colors.dart';
import '../../common/app_styles.dart';
import '../../screens/poe_calculator_screen.dart';
import '../../screens/settings_screen.dart';
import '../export_button.dart';

/// Tek bir kılavuz adımını gösterir; varsa eylem butonunu da çalıştırır.
class GuideStepCard extends ConsumerStatefulWidget {
  const GuideStepCard({super.key, required this.step, required this.isDark});

  final GuideStep step;
  final bool isDark;

  @override
  ConsumerState<GuideStepCard> createState() => _GuideStepCardState();
}

class _GuideStepCardState extends ConsumerState<GuideStepCard> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final isDark = widget.isDark;
    final hasDetails =
        step.expectedResult != null ||
        step.onFailure != null ||
        step.tip != null;

    final completed = ref.watch(completedStepsProvider).contains(step.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppStyles.modernCard(isDark),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Adımı yapıldı olarak işaretle; durum kalıcı saklanır.
                _StepCheckbox(
                  completed: completed,
                  onTap:
                      () => ref
                          .read(completedStepsProvider.notifier)
                          .toggle(step.id),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    step.title,
                    style: AppStyles.cardTitle(isDark).copyWith(
                      fontSize: 15,
                      // Tamamlanan adımın başlığı üstü çizili ve soluk.
                      decoration: completed ? TextDecoration.lineThrough : null,
                      color:
                          completed
                              ? (isDark
                                  ? AppColors.slate400
                                  : AppColors.slate600)
                              : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _RichBody(text: step.body, isDark: isDark),

            if (hasDetails) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _expanded ? 'Detayları gizle' : 'Detaylar',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_expanded) ...[
              if (step.expectedResult != null)
                _DetailRow(
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.emerald,
                  label: 'Beklenen sonuç',
                  text: step.expectedResult!,
                  isDark: isDark,
                ),
              if (step.onFailure != null)
                _DetailRow(
                  icon: Icons.error_outline_rounded,
                  color: AppColors.amber,
                  label: 'Sonuç alınamazsa',
                  text: step.onFailure!,
                  isDark: isDark,
                ),
              if (step.tip != null)
                _DetailRow(
                  icon: Icons.lightbulb_outline_rounded,
                  color: AppColors.purple,
                  label: 'Saha ipucu',
                  text: step.tip!,
                  isDark: isDark,
                ),
            ],

            if (step.action != null &&
                step.action!.type != GuideActionType.none) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _runAction(step.action!),
                  icon: Icon(_iconFor(step.action!.type), size: 18),
                  label: Text(step.action!.label),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static IconData _iconFor(GuideActionType type) {
    switch (type) {
      case GuideActionType.startScan:
        return Icons.radar_rounded;
      case GuideActionType.openSettings:
        return Icons.settings_rounded;
      case GuideActionType.exportReport:
        return Icons.ios_share_rounded;
      case GuideActionType.addDefaultCameraRanges:
        return Icons.playlist_add_rounded;
      case GuideActionType.openPoeCalculator:
        return Icons.bolt_rounded;
      case GuideActionType.none:
        return Icons.info_outline_rounded;
    }
  }

  Future<void> _runAction(GuideAction action) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    switch (action.type) {
      case GuideActionType.startScan:
        _applyScanType(action.value);
        ref.read(scanControllerProvider.notifier).start();
        // Kılavuzdan çıkıp ilerlemeyi görebilmesi için ana ekrana dön.
        navigator.popUntil((route) => route.isFirst);

      case GuideActionType.openSettings:
        await navigator.push(
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        );

      case GuideActionType.exportReport:
        final devices = ref.read(scannedDevicesProvider);
        if (devices.isEmpty) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Önce bir tarama yapın, sonra rapor alın'),
            ),
          );
          return;
        }
        if (!mounted) return;
        await showExportSheet(
          context,
          ref,
          devices: devices,
          scanType: ref.read(scanTypeProvider),
        );

      case GuideActionType.addDefaultCameraRanges:
        await _addRanges(action.value, messenger);

      case GuideActionType.openPoeCalculator:
        await navigator.push(
          MaterialPageRoute(builder: (_) => const PoeCalculatorScreen()),
        );

      case GuideActionType.none:
        break;
    }
  }

  void _applyScanType(String? value) {
    final notifier = ref.read(scanTypeProvider.notifier);
    switch (value) {
      case 'extreme':
        notifier.state = ScanType.extreme;
        ref.read(isAdvancedTabProvider.notifier).state = true;
      case 'advanced':
        notifier.state = ScanType.advanced;
        ref.read(isAdvancedTabProvider.notifier).state = true;
      default:
        notifier.state = ScanType.simple;
        ref.read(isAdvancedTabProvider.notifier).state = false;
    }
  }

  /// Kılavuzdaki fabrika ayarı aralıklarını özel aralık listesine ekler.
  Future<void> _addRanges(
    String? value,
    ScaffoldMessengerState messenger,
  ) async {
    if (value == null || value.isEmpty) return;

    final settings = ref.read(settingsServiceProvider).valueOrNull;
    if (settings == null) return;

    final existing = settings.getCustomRanges();
    final incoming = value
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);

    final merged = <String>[...existing];
    var added = 0;
    for (final range in incoming) {
      if (merged.contains(range)) continue;
      merged.add(range);
      added++;
    }

    if (added == 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Bu aralıklar zaten ekli')),
      );
      return;
    }

    await settings.setCustomRanges(merged);
    ref.invalidate(scanConfigProvider);

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '$added aralık eklendi. Artık bu ağlar da taranacak — '
          'kaldırmak için Ayarlar → Taranacak Ağ.',
        ),
        duration: const Duration(seconds: 5),
      ),
    );
  }
}

/// Kılavuz adımını tamamlandı olarak işaretleyen daire.
class _StepCheckbox extends StatelessWidget {
  const _StepCheckbox({required this.completed, required this.onTap});

  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: completed ? AppColors.emerald : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: completed ? AppColors.emerald : AppColors.slate400,
              width: 2,
            ),
          ),
          child:
              completed
                  ? const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: Colors.white,
                  )
                  : null,
        ),
      ),
    );
  }
}

/// `- ` ile başlayan satırları madde, ``` blokları monospace gösterir.
///
/// Tam bir Markdown motoru yerine kılavuzda fiilen kullanılan alt küme
/// destekleniyor; ek bağımlılık getirmemek için.
class _RichBody extends StatelessWidget {
  const _RichBody({required this.text, required this.isDark});

  final String text;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[];
    final lines = text.split('\n');

    var inCodeBlock = false;
    final codeBuffer = <String>[];

    void flushCode() {
      if (codeBuffer.isEmpty) return;
      blocks.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:
                isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : AppColors.slate900.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            codeBuffer.join('\n'),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              // Kod bloğu arka planı temaya göre değişiyor; metin de açıkça
              // temaya bağlanır, ambient varsayılana güvenilmez.
              color: isDark ? Colors.white : AppColors.slate900,
            ),
          ),
        ),
      );
      codeBuffer.clear();
    }

    for (final line in lines) {
      if (line.trimLeft().startsWith('```')) {
        if (inCodeBlock) flushCode();
        inCodeBlock = !inCodeBlock;
        continue;
      }

      if (inCodeBlock) {
        codeBuffer.add(line);
        continue;
      }

      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        blocks.add(const SizedBox(height: 6));
        continue;
      }

      if (trimmed.startsWith('- ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2, bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: AppStyles.cardSubtitle(isDark)),
                Expanded(child: _boldAware(trimmed.substring(2), isDark)),
              ],
            ),
          ),
        );
        continue;
      }

      blocks.add(_boldAware(trimmed, isDark));
    }

    flushCode();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }

  /// `**kalın**` işaretlemesini uygular.
  Widget _boldAware(String line, bool isDark) {
    final base = AppStyles.cardSubtitle(isDark).copyWith(height: 1.45);
    final spans = <TextSpan>[];
    final pattern = RegExp(r'\*\*([^*]+)\*\*');

    var index = 0;
    for (final match in pattern.allMatches(line)) {
      if (match.start > index) {
        spans.add(TextSpan(text: line.substring(index, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      );
      index = match.end;
    }
    if (index < line.length) {
      spans.add(TextSpan(text: line.substring(index)));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: RichText(text: TextSpan(style: base, children: spans)),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.text,
    required this.isDark,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String text;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
