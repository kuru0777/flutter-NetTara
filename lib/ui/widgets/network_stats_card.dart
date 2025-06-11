import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/providers.dart';

class NetworkStatsCard extends ConsumerStatefulWidget {
  const NetworkStatsCard({super.key});

  @override
  ConsumerState<NetworkStatsCard> createState() => _NetworkStatsCardState();
}

class _NetworkStatsCardState extends ConsumerState<NetworkStatsCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // ScrollController'ı NestedScrollView'den alacağız
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupScrollListener();
    });
  }

  void _setupScrollListener() {
    final scrollController = PrimaryScrollController.of(context);
    scrollController.addListener(() {
      final scrollOffset = scrollController.offset;
      if (scrollOffset > 80) {
        if (!_animationController.isCompleted) {
          _animationController.forward();
        }
      } else {
        if (_animationController.isCompleted) {
          _animationController.reverse();
        }
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final devices = ref.watch(deviceListProvider);
    final scanHistory = ref.watch(scanHistoryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            margin: EdgeInsets.symmetric(
              horizontal: 16 + (10 * (1 - _scaleAnimation.value)),
              vertical: 8,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors:
                    isDark
                        ? [const Color(0xFF1E293B), const Color(0xFF334155)]
                        : [Colors.white, const Color(0xFFF8FAFC)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color:
                      isDark
                          ? Colors.black.withOpacity(0.3)
                          : Colors.grey.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.network_check_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ağ İstatistikleri',
                              style: Theme.of(
                                context,
                              ).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color:
                                    isDark
                                        ? Colors.white
                                        : const Color(0xFF1E293B),
                              ),
                            ),
                            Text(
                              'Güncel ağ durumu',
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(
                                color:
                                    isDark
                                        ? Colors.grey
                                        : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  devices.when(
                    loading:
                        () => const Center(
                          child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                    error:
                        (error, stack) => Text(
                          'Hata: $error',
                          style: const TextStyle(fontSize: 12),
                        ),
                    data: (deviceList) {
                      final totalDevices = deviceList.length;
                      final activeDevices = deviceList.length;

                      return scanHistory.when(
                        loading:
                            () => _buildCompactStatsGrid(
                              context,
                              totalDevices,
                              activeDevices,
                              null,
                              isDark,
                            ),
                        error:
                            (error, stack) => _buildCompactStatsGrid(
                              context,
                              totalDevices,
                              activeDevices,
                              null,
                              isDark,
                            ),
                        data: (history) {
                          final lastScan =
                              history.isNotEmpty
                                  ? history.first.scanDate
                                  : null;
                          return _buildCompactStatsGrid(
                            context,
                            totalDevices,
                            activeDevices,
                            lastScan,
                            isDark,
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactStatsGrid(
    BuildContext context,
    int totalDevices,
    int activeDevices,
    DateTime? lastScan,
    bool isDark,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildCompactStatItem(
            context,
            'Toplam',
            totalDevices.toString(),
            Icons.devices_rounded,
            const Color(0xFF059669),
            isDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildCompactStatItem(
            context,
            'Aktif',
            activeDevices.toString(),
            Icons.wifi_rounded,
            const Color(0xFFDC2626),
            isDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildCompactStatItem(
            context,
            'Son Tarama',
            lastScan != null ? DateFormat('HH:mm').format(lastScan) : '-',
            Icons.schedule_rounded,
            const Color(0xFF7C3AED),
            isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              isDark ? Colors.white.withOpacity(0.1) : color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isDark ? Colors.grey : const Color(0xFF64748B),
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
