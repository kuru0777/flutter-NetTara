import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/scan_history_model.dart';
import '../../providers/providers.dart';
import '../../services/scan_diff_service.dart';
import '../common/app_colors.dart';
import '../common/common_widgets.dart';
import '../widgets/diff_change_tile.dart';

/// İki geçmiş taramayı yan yana karşılaştırır.
///
/// Ana ekrandaki değişiklik şeridi yalnızca son iki taramayı gösterir; bu
/// ekran teknisyenin herhangi iki ziyareti (ör. kurulum günü vs. bugün)
/// karşılaştırmasını sağlar.
class ComparisonScreen extends ConsumerStatefulWidget {
  const ComparisonScreen({super.key});

  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen> {
  /// Seçilen iki taramanın id'leri (kutu A ve kutu B). Kutu sırası yönü
  /// belirlemez; karşılaştırma her zaman kronolojik (eski → yeni) hesaplanır.
  /// Null ise varsayılan (en yeni iki tarama) kullanılır.
  int? _scanAId;
  int? _scanBId;

  static final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final historyAsync = ref.watch(scanHistoryProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CommonWidgets.modernAppBar(
        title: 'Tarama Karşılaştır',
        isDark: isDark,
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary,
              ...AppColors.backgroundGradient(isDark).colors,
            ],
          ),
        ),
        child: SafeArea(
          child: historyAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (error, _) => Center(
                  child: CommonWidgets.errorCard(
                    'Geçmiş yüklenemedi: $error',
                    isDark,
                  ),
                ),
            data: (scans) => _buildBody(scans, isDark),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(List<ScanHistoryEntry> scans, bool isDark) {
    if (scans.length < 2) {
      return CommonWidgets.emptyState(
        title: 'Karşılaştırma İçin Yetersiz',
        message:
            'İki taramayı karşılaştırmak için en az iki kayıtlı tarama '
            'gerekir. Şu an ${scans.length} tarama var.',
        icon: Icons.compare_arrows_rounded,
        isDark: isDark,
      );
    }

    // scanHistoryProvider en yeniden eskiye sıralar.
    // Varsayılan: kutu A = ikinci yeni (eski), kutu B = en yeni.
    final scanA = _resolve(scans, _scanAId) ?? scans[1];
    final scanB = _resolve(scans, _scanBId) ?? scans[0];

    final sameScan = scanA.id == scanB.id;

    // Yön her zaman kronolojik: eski tarama → yeni tarama. Böylece
    // "Yeni cihaz" / "Ayrılan cihaz" etiketleri, hangi kutuya hangi taramanın
    // konulduğundan bağımsız olarak doğru kalır.
    final older = scanA.scanDate.isAfter(scanB.scanDate) ? scanB : scanA;
    final newer = identical(older, scanA) ? scanB : scanA;

    final diff = ref
        .read(scanDiffServiceProvider)
        .compare(
          previous: older.devices,
          current: newer.devices,
          previousDate: older.scanDate,
          currentDate: newer.scanDate,
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _ScanPicker(
          key: const ValueKey('scanPickerA'),
          label: 'Tarama A',
          scans: scans,
          selected: scanA,
          isDark: isDark,
          onChanged: (entry) => setState(() => _scanAId = entry.id),
        ),
        const SizedBox(height: 6),
        _ScanPicker(
          key: const ValueKey('scanPickerB'),
          label: 'Tarama B',
          scans: scans,
          selected: scanB,
          isDark: isDark,
          onChanged: (entry) => setState(() => _scanBId = entry.id),
        ),
        const SizedBox(height: 12),

        if (sameScan)
          _Note(
            'Aynı tarama seçili; karşılaştırma için iki farklı tarama seçin.',
            isDark,
          )
        else ...[
          _DirectionCaption(
            older: older.scanDate,
            newer: newer.scanDate,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _SummaryCard(diff: diff, isDark: isDark),
          const SizedBox(height: 16),
          if (diff.isEmpty)
            _Note('Bu iki tarama arasında değişiklik yok.', isDark)
          else
            for (final change in diff.changes)
              DiffChangeTile(change: change, isDark: isDark),
        ],
      ],
    );
  }

  static ScanHistoryEntry? _resolve(List<ScanHistoryEntry> scans, int? id) {
    if (id == null) return null;
    for (final scan in scans) {
      if (scan.id == id) return scan;
    }
    // Seçilen tarama silinmişse varsayılana düş.
    return null;
  }
}

class _ScanPicker extends StatelessWidget {
  const _ScanPicker({
    super.key,
    required this.label,
    required this.scans,
    required this.selected,
    required this.isDark,
    required this.onChanged,
  });

  final String label;
  final List<ScanHistoryEntry> scans;
  final ScanHistoryEntry selected;
  final bool isDark;
  final ValueChanged<ScanHistoryEntry> onChanged;

  static final _formatter = DateFormat('dd.MM.yyyy HH:mm');

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.slate400 : AppColors.slate600,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isExpanded: true,
                value: selected.id,
                items:
                    scans
                        .map(
                          (scan) => DropdownMenuItem(
                            value: scan.id,
                            child: Text(
                              '${_formatter.format(scan.scanDate)} · '
                              '${scan.deviceCount} cihaz',
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                onChanged: (id) {
                  if (id == null) return;
                  final entry = scans.firstWhere((s) => s.id == id);
                  onChanged(entry);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Karşılaştırmanın kronolojik yönünü açıkça gösterir (eski → yeni).
class _DirectionCaption extends StatelessWidget {
  const _DirectionCaption({
    required this.older,
    required this.newer,
    required this.isDark,
  });

  final DateTime older;
  final DateTime newer;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: isDark ? AppColors.slate400 : AppColors.slate600,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            _ComparisonScreenState._dateFormat.format(older),
            style: style,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 16,
            color: AppColors.primary,
          ),
        ),
        Flexible(
          child: Text(
            _ComparisonScreenState._dateFormat.format(newer),
            style: style,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.diff, required this.isDark});

  final ScanDiff diff;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    // Port açılması güvenlik açısından en dikkat çekici tür; ayrılan cihaz
    // ve kapanan portla birlikte özet sayaçlarda gösterilir.
    final metrics = <(String, int, Color)>[
      ('Yeni', diff.appeared.length, AppColors.amber),
      ('Ayrılan', diff.disappeared.length, AppColors.slate600),
      ('IP değişen', diff.ipChanges.length, AppColors.primary),
      ('Port açılan', diff.portsOpened.length, AppColors.red),
      ('Port kapanan', diff.portsClosed.length, AppColors.emerald),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.slate400.withValues(alpha: 0.3),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        runSpacing: 14,
        children: [
          for (final (label, count, color) in metrics)
            SizedBox(
              width: 64,
              child: Column(
                children: [
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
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

class _Note extends StatelessWidget {
  const _Note(this.text, this.isDark);

  final String text;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? AppColors.slate400 : AppColors.slate700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
