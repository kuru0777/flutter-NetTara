import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';
import '../widgets/history/history_app_bar.dart';
import '../widgets/history/clear_history_dialog.dart';
import '../widgets/history/history_list_empty_state.dart';
import '../widgets/history/history_list_item.dart';
import '../widgets/history/history_loading_error_states.dart';
import 'comparison_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(scanHistoryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Karşılaştırma için en az iki tarama gerekir; yoksa buton gizlenir.
    final canCompare = (history.valueOrNull?.length ?? 0) >= 2;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: HistoryAppBar(
        isDark: isDark,
        onBackPressed: () => Navigator.of(context).pop(),
        onClearPressed: () => ClearHistoryDialog.show(context, ref),
        onComparePressed:
            canCompare
                ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ComparisonScreen(),
                  ),
                )
                : null,
      ),
      body: Container(
        decoration: BoxDecoration(gradient: _buildBackgroundGradient(isDark)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: history.when(
              loading: () => HistoryLoadingErrorStates.loading(),
              error:
                  (err, stack) => HistoryLoadingErrorStates.error(err, isDark),
              data: (scans) => _buildContent(scans, isDark),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(List scans, bool isDark) {
    if (scans.isEmpty) {
      return HistoryListEmptyState(isDark: isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: scans.length,
      itemBuilder: (context, index) {
        final entry = scans[index];
        return HistoryListItem(entry: entry, isDark: isDark);
      },
    );
  }

  LinearGradient _buildBackgroundGradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors:
          isDark
              ? [const Color(0xFF3B82F6), Colors.grey[900]!, Colors.grey[800]!]
              : [const Color(0xFF3B82F6), Colors.grey[50]!, Colors.white],
    );
  }
}
