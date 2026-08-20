import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../providers/providers.dart';
import '../common/app_colors.dart';

/// Taranan ağın özet istatistikleri.
///
/// Eski sürümde "Toplam" ve "Aktif" sayaçları aynı listenin uzunluğuna
/// bağlanmıştı, yani her zaman aynı sayıyı gösteriyorlardı. Artık bunlar
/// gerçek çevrimiçi sayısı, riskli cihaz sayısı ve yeni cihaz sayısıdır.
class NetworkStatsCard extends ConsumerStatefulWidget {
  const NetworkStatsCard({super.key});

  @override
  ConsumerState<NetworkStatsCard> createState() => _NetworkStatsCardState();
}

class _NetworkStatsCardState extends ConsumerState<NetworkStatsCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _scaleAnimation;
  ScrollController? _scrollController;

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _attachScrollListener();
    });
  }

  void _attachScrollListener() {
    _scrollController = PrimaryScrollController.maybeOf(context);
    _scrollController?.addListener(_onScroll);
  }

  void _onScroll() {
    final offset = _scrollController?.offset ?? 0;
    if (offset > 80) {
      if (!_animationController.isCompleted) _animationController.forward();
    } else {
      if (_animationController.isCompleted) _animationController.reverse();
    }
  }

  @override
  void dispose() {
    // Listener sökülmezse kart yok edildikten sonra da çağrılmaya devam eder.
    _scrollController?.removeListener(_onScroll);
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(networkStatsProvider);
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
                        ? [AppColors.slate900, AppColors.slate700]
                        : [Colors.white, const Color(0xFFF8FAFC)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color:
                      isDark
                          ? Colors.black.withValues(alpha: 0.3)
                          : Colors.grey.withValues(alpha: 0.1),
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
                  _Header(isDark: isDark, lastScan: stats.lastScan),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _StatItem(
                          label: 'Cihaz',
                          value: stats.totalDevices.toString(),
                          icon: Icons.devices_rounded,
                          color: AppColors.primary,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatItem(
                          label: 'Çevrimiçi',
                          value: stats.onlineDevices.toString(),
                          icon: Icons.wifi_rounded,
                          color: AppColors.emerald,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatItem(
                          label: 'Riskli',
                          value: stats.riskyDevices.toString(),
                          icon: Icons.gpp_maybe_rounded,
                          color:
                              stats.riskyDevices > 0
                                  ? AppColors.red
                                  : AppColors.slate400,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatItem(
                          label: 'Yeni',
                          value: stats.newDevices.toString(),
                          icon: Icons.fiber_new_rounded,
                          color:
                              stats.newDevices > 0
                                  ? AppColors.amber
                                  : AppColors.slate400,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isDark, this.lastScan});

  final bool isDark;
  final DateTime? lastScan;

  static final _timeFormat = DateFormat('dd.MM HH:mm');

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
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
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
              Text(
                lastScan == null
                    ? 'Henüz tarama yapılmadı'
                    : 'Son tarama: ${_timeFormat.format(lastScan!)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color:
            isDark
                ? Colors.white.withValues(alpha: 0.05)
                : color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : color.withValues(alpha: 0.2),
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
              color: isDark ? Colors.white : AppColors.slate900,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isDark ? AppColors.slate400 : AppColors.slate600,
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
