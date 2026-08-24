import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/device_model.dart';
import '../../models/scan_progress.dart';
import '../../providers/providers.dart';
import '../common/app_colors.dart';

/// Tarama başlatma / durdurma ve ilerleme gösterimi.
class ScanControls extends ConsumerWidget {
  const ScanControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanType = ref.watch(scanTypeProvider);
    final isAdvancedTab = ref.watch(isAdvancedTabProvider);
    final progress = ref.watch(scanControllerProvider);
    final config = ref.watch(scanConfigProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              isDark
                  ? [AppColors.slate900, AppColors.slate700]
                  : [Colors.white, const Color(0xFFF8FAFC)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:
                isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (isAdvancedTab) ...[
              _PortScanToggle(scanType: scanType),
              const SizedBox(height: 16),
            ],

            if (scanType != ScanType.simple) ...[
              _ScanWarning(scanType: scanType),
              const SizedBox(height: 16),
            ],

            // Taranacak ağ özeti — kullanıcı neyin taranacağını görmeli.
            _TargetSummary(hostCount: config?.totalHosts, isDark: isDark),
            const SizedBox(height: 16),

            if (progress.phase.isRunning)
              _ProgressPanel(progress: progress, isDark: isDark)
            else
              _StartButton(scanType: scanType),

            if (progress.phase == ScanPhase.failed &&
                progress.error != null) ...[
              const SizedBox(height: 16),
              _ErrorBanner(message: progress.error!),
            ],
          ],
        ),
      ),
    );
  }
}

class _PortScanToggle extends ConsumerWidget {
  const _PortScanToggle({required this.scanType});

  final ScanType scanType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isExtreme = scanType == ScanType.extreme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              isExtreme
                  ? [AppColors.red, const Color(0xFFDC2626)]
                  : [AppColors.purple, const Color(0xFF7C3AED)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isExtreme ? Icons.security_rounded : Icons.tune_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Port Tarama',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'Açık portları ve servisleri tespit eder (IP kamera vb.)',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: isExtreme,
            onChanged: (value) {
              ref
                  .read(scanTypeProvider.notifier)
                  .set(value ? ScanType.extreme : ScanType.advanced);
            },
            activeThumbColor: Colors.white,
            activeTrackColor: Colors.white.withValues(alpha: 0.3),
            inactiveThumbColor: Colors.white.withValues(alpha: 0.7),
            inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
          ),
        ],
      ),
    );
  }
}

class _ScanWarning extends StatelessWidget {
  const _ScanWarning({required this.scanType});

  final ScanType scanType;

  @override
  Widget build(BuildContext context) {
    final message =
        scanType == ScanType.extreme
            ? 'Ekstrem tarama çok sayıda ağı ve portu taradığı için uzun '
                'sürebilir. Tarama sırasında istediğiniz an durdurabilirsiniz.'
            : 'Gelişmiş tarama birden çok ağı taradığı için normalden uzun '
                'sürebilir.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.amber.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.amber,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.amber,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Taranacak adres sayısını gösterir.
class _TargetSummary extends ConsumerWidget {
  const _TargetSummary({required this.hostCount, required this.isDark});

  final int? hostCount;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iface = ref.watch(activeInterfaceProvider);

    final String text;
    if (hostCount == null || hostCount == 0) {
      text = 'Taranacak ağ belirlenemedi';
    } else if (iface != null) {
      text = '${iface.name} · $hostCount adres taranacak';
    } else {
      text = '$hostCount adres taranacak';
    }

    return Row(
      children: [
        Icon(
          Icons.lan_rounded,
          size: 16,
          color: isDark ? AppColors.slate400 : AppColors.slate600,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ),
      ],
    );
  }
}

class _StartButton extends ConsumerWidget {
  const _StartButton({required this.scanType});

  final ScanType scanType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => ref.read(scanControllerProvider.notifier).start(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                // Dar telefon ekranlarında "Ekstrem Port Taraması" gibi uzun
                // etiketler butonu taşırıyordu; metin esnetilebilir olmalı.
                Flexible(
                  child: Text(
                    _buttonText(scanType),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _buttonText(ScanType scanType) {
    switch (scanType) {
      case ScanType.simple:
        return 'Basit Ağ Taraması';
      case ScanType.advanced:
        return 'Gelişmiş Ağ Taraması';
      case ScanType.extreme:
        return 'Ekstrem Port Taraması';
    }
  }
}

/// Tarama sürerken gösterilen ilerleme çubuğu ve durdurma butonu.
class _ProgressPanel extends ConsumerWidget {
  const _ProgressPanel({required this.progress, required this.isDark});

  final ScanProgress progress;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remaining = progress.estimatedRemaining;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                progress.phase.label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
            Text(
              '%${progress.percent}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            // Hazırlık aşamasında yüzde anlamsızdır; belirsiz çubuk gösterilir.
            value:
                progress.phase == ScanPhase.preparing
                    ? null
                    : progress.fraction,
            minHeight: 8,
            backgroundColor:
                isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : AppColors.primary.withValues(alpha: 0.12),
            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
          ),
        ),
        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: Text(
                _detailLine(progress),
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (remaining != null)
              Text(
                'Kalan ~${_formatDuration(remaining)}',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => ref.read(scanControllerProvider.notifier).cancel(),
            icon: const Icon(Icons.stop_rounded, color: AppColors.red),
            label: const Text(
              'Taramayı Durdur',
              style: TextStyle(
                color: AppColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.red, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _detailLine(ScanProgress progress) {
    final parts = <String>[];
    if (progress.totalHosts > 0) {
      parts.add('${progress.scannedHosts}/${progress.totalHosts} adres');
    }
    if (progress.devices.isNotEmpty) {
      parts.add('${progress.devices.length} cihaz bulundu');
    }
    if (progress.currentTarget != null) {
      parts.add(progress.currentTarget!);
    }
    return parts.join(' · ');
  }

  static String _formatDuration(Duration duration) {
    if (duration.inMinutes >= 1) {
      return '${duration.inMinutes} dk ${duration.inSeconds % 60} sn';
    }
    return '${duration.inSeconds} sn';
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.red,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.red, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
