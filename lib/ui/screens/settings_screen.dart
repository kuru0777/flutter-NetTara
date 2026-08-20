import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../providers/providers.dart';
import '../../services/history_service.dart';
import '../common/app_colors.dart';
import '../common/app_styles.dart';
import '../common/common_widgets.dart';
import '../widgets/settings/identification_card.dart';
import '../widgets/settings/scan_settings_cards.dart';
import '../widgets/settings/support_card.dart';
import '../widgets/settings/theme_settings_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsService = ref.watch(settingsServiceProvider).valueOrNull;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CommonWidgets.modernAppBar(
        title: 'Ayarlar',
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
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: [
                const ThemeSettingsCard(),
                const SizedBox(height: 24),
                if (settingsService != null) ...[
                  ScanTargetCard(
                    settingsService: settingsService,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 24),
                  ScanPerformanceCard(
                    settingsService: settingsService,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 24),
                  IdentificationCard(
                    settingsService: settingsService,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 24),
                ],
                const DataManagementCard(),
                const SizedBox(height: 24),
                SupportCard(isDark: isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Geçmiş veritabanının durumu ve temizleme işlemleri.
class DataManagementCard extends ConsumerWidget {
  const DataManagementCard({super.key});

  static final _dateFormat = DateFormat('dd.MM.yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stats = ref.watch(historyStatsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonWidgets.sectionHeader(
          title: 'Veri Yönetimi',
          icon: Icons.storage_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        CommonWidgets.modernCard(
          isDark: isDark,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              stats.when(
                loading: () => const LinearProgressIndicator(),
                error:
                    (error, _) => Text(
                      'İstatistikler okunamadı: $error',
                      style: const TextStyle(color: AppColors.red),
                    ),
                data: (data) => _StatsSummary(stats: data, isDark: isDark),
              ),
              const SizedBox(height: 20),

              _ActionTile(
                icon: Icons.auto_delete_outlined,
                color: AppColors.amber,
                title: '90 Günden Eski Kayıtları Sil',
                subtitle: 'Eski taramaları temizleyerek yer açar',
                isDark: isDark,
                onTap: () => _deleteOld(context, ref),
              ),
              const Divider(height: 24),
              _ActionTile(
                icon: Icons.delete_forever_rounded,
                color: AppColors.red,
                title: 'Tüm Geçmişi Sil',
                subtitle: 'Tarama geçmişi ve cihaz IP geçmişi silinir',
                isDark: isDark,
                onTap: () => _clearAll(context, ref),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _deleteOld(BuildContext context, WidgetRef ref) async {
    final service = ref.read(historyServiceProvider);
    final cutoff = DateTime.now().subtract(const Duration(days: 90));

    final deleted = await service.deleteScansBefore(cutoff);
    await service.pruneIpHistory(retention: const Duration(days: 90));

    ref.invalidate(scanHistoryProvider);
    ref.invalidate(ipHistoryProvider);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$deleted eski tarama kaydı silindi')),
    );
  }

  Future<void> _clearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Tüm Geçmiş Silinsin mi?'),
            content: const Text(
              'Tüm tarama kayıtları, cihaz IP geçmişi ve verdiğiniz '
              'etiketler kalıcı olarak silinecek. Bu işlem geri alınamaz.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.red),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Sil'),
              ),
            ],
          ),
    );

    if (confirmed != true) return;

    await ref.read(historyServiceProvider).clearAllHistory();
    ref.invalidate(scanHistoryProvider);
    ref.invalidate(ipHistoryProvider);

    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tüm geçmiş silindi')));
  }
}

class _StatsSummary extends StatelessWidget {
  const _StatsSummary({required this.stats, required this.isDark});

  final HistoryStats stats;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatBox(
            label: 'Tarama',
            value: stats.scanCount.toString(),
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatBox(
            label: 'İzlenen Cihaz',
            value: stats.trackedDeviceCount.toString(),
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatBox(
            label: 'En Eski Kayıt',
            value:
                stats.oldestScan == null
                    ? '—'
                    : DataManagementCard._dateFormat.format(stats.oldestScan!),
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: AppStyles.iconContainer(color),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppStyles.cardTitle(isDark)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppStyles.cardSubtitle(isDark)),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? Colors.white38 : AppColors.slate400,
            ),
          ],
        ),
      ),
    );
  }
}
