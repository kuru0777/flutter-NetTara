import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/device_model.dart';
import '../../models/guide.dart';
import '../../providers/providers.dart';
import '../common/app_colors.dart';
import '../common/common_widgets.dart';
import '../widgets/guide/guide_step_card.dart';

/// Kılavuz listesi ve seçilen kılavuzun adımları.
class GuideScreen extends ConsumerWidget {
  const GuideScreen({super.key, this.initialGuideId});

  /// Doğrudan bir kılavuzla açmak için (cihaz detayından atlanınca).
  final String? initialGuideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final guidesAsync = ref.watch(guidesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CommonWidgets.modernAppBar(
        title: 'Kılavuz',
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
          child: guidesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (error, _) => Center(
                  child: CommonWidgets.errorCard(
                    'Kılavuzlar yüklenemedi: $error',
                    isDark,
                  ),
                ),
            data: (guides) {
              if (guides.isEmpty) {
                return CommonWidgets.emptyState(
                  title: 'Kılavuz Yok',
                  message: 'Henüz yüklenmiş bir kılavuz bulunmuyor',
                  icon: Icons.menu_book_rounded,
                  isDark: isDark,
                );
              }

              final initialIndex = _initialIndex(guides);

              return DefaultTabController(
                length: guides.length,
                initialIndex: initialIndex,
                child: Column(
                  children: [
                    _GuideTabBar(guides: guides),
                    Expanded(
                      child: TabBarView(
                        children:
                            guides
                                .map(
                                  (g) => _GuideBody(guide: g, isDark: isDark),
                                )
                                .toList(),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  int _initialIndex(List<Guide> guides) {
    if (initialGuideId == null) return 0;
    final index = guides.indexWhere((g) => g.id == initialGuideId);
    return index < 0 ? 0 : index;
  }
}

class _GuideTabBar extends StatelessWidget {
  const _GuideTabBar({required this.guides});

  final List<Guide> guides;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TabBar(
        padding: const EdgeInsets.all(4),
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.primaryDark,
        unselectedLabelColor: Colors.white,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        dividerColor: Colors.transparent,
        tabs: guides.map((g) => Tab(height: 40, text: _shortTitle(g))).toList(),
      ),
    );
  }

  static String _shortTitle(Guide guide) {
    switch (guide.id) {
      case 'camera':
        return 'Kamera';
      case 'switch':
        return 'Switch';
      default:
        return guide.title;
    }
  }
}

class _GuideBody extends ConsumerStatefulWidget {
  const _GuideBody({required this.guide, required this.isDark});

  final Guide guide;
  final bool isDark;

  @override
  ConsumerState<_GuideBody> createState() => _GuideBodyState();
}

class _GuideBodyState extends ConsumerState<_GuideBody> {
  final _searchController = TextEditingController();
  var _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final isDark = widget.isDark;

    final allStepIds = [
      for (final section in guide.sections)
        for (final step in section.steps) step.id,
    ];
    final completed = ref.watch(completedStepsProvider);
    final doneCount = allStepIds.where(completed.contains).length;

    final visibleSections = guide.filteredSections(_query);
    final searching = _query.trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(
          guide.title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          guide.subtitle,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
          ),
        ),
        const SizedBox(height: 12),

        _GuideSearchField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 12),

        // Arama sırasında ilerleme ve giriş uyarısı gizlenir; ekran
        // sonuçlara odaklanır.
        if (!searching) ...[
          _GuideProgress(
            done: doneCount,
            total: allStepIds.length,
            isDark: isDark,
            onReset:
                doneCount == 0
                    ? null
                    : () => ref
                        .read(completedStepsProvider.notifier)
                        .reset(allStepIds),
          ),
          const SizedBox(height: 16),
          if (guide.keyFact != null) _KeyFactCard(fact: guide.keyFact!),
        ],

        if (searching && visibleSections.isEmpty)
          _NoSearchResult(query: _query, isDark: isDark),

        for (final section in visibleSections) ...[
          const SizedBox(height: 24),
          _SectionHeader(section: section, isDark: isDark),
          const SizedBox(height: 12),
          for (final step in section.steps)
            GuideStepCard(step: step, isDark: isDark),
        ],
      ],
    );
  }
}

class _GuideSearchField extends StatelessWidget {
  const _GuideSearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Kılavuzda ara (ör. RTSP, PoE, 554)',
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon:
            controller.text.isEmpty
                ? null
                : IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
      ),
    );
  }
}

class _NoSearchResult extends StatelessWidget {
  const _NoSearchResult({required this.query, required this.isDark});

  final String query;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 40,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
          ),
          const SizedBox(height: 8),
          Text(
            '"$query" için sonuç bulunamadı',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kılavuzun tamamlanma oranını gösterir ve sıfırlama sunar.
class _GuideProgress extends StatelessWidget {
  const _GuideProgress({
    required this.done,
    required this.total,
    required this.isDark,
    this.onReset,
  });

  final int done;
  final int total;
  final bool isDark;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : done / total;
    final allDone = done == total && total > 0;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    allDone
                        ? Icons.check_circle_rounded
                        : Icons.checklist_rounded,
                    size: 16,
                    color: allDone ? AppColors.emerald : AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    allDone
                        ? 'Tüm adımlar tamamlandı'
                        : '$done / $total adım tamamlandı',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 6,
                  backgroundColor:
                      isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : AppColors.primary.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation(
                    allDone ? AppColors.emerald : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onReset != null)
          TextButton(
            onPressed: onReset,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            child: const Text('Sıfırla', style: TextStyle(fontSize: 12)),
          ),
      ],
    );
  }
}

/// Kılavuzun başındaki, yanlış anlaşılmayı önleyen uyarı.
class _KeyFactCard extends StatelessWidget {
  const _KeyFactCard({required this.fact});

  final String fact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.priority_high_rounded,
            color: AppColors.amber,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Önce şunu bilin',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.amber,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  fact,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : AppColors.slate900,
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.section, required this.isDark});

  final GuideSection section;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        if (section.summary != null) ...[
          const SizedBox(height: 4),
          Text(
            section.summary!,
            style: TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ],
      ],
    );
  }
}

/// Cihaz sınıfına uygun kılavuzu açar; yoksa hiçbir şey yapmaz.
Future<void> openGuideForDevice(
  BuildContext context,
  WidgetRef ref,
  Device device,
) async {
  final guide = await ref
      .read(guideServiceProvider)
      .forDeviceClass(device.classification.deviceClass);

  if (!context.mounted) return;

  if (guide == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bu cihaz türü için kılavuz bulunmuyor')),
    );
    return;
  }

  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => GuideScreen(initialGuideId: guide.id)),
  );
}
