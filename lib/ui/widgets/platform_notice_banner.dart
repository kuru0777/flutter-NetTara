import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../services/platform_capabilities.dart';
import '../common/app_colors.dart';

/// Platformun tarama yeteneklerindeki kısıtı kullanıcıya açıklar.
///
/// Örneğin Android'de ARP tablosu okunamadığı için MAC adresi ve üretici
/// bilgisi gösterilemez. Bunu sessizce boş bırakmak yerine nedenini
/// söylemek, kullanıcının sonucu yanlış yorumlamasını önler.
class PlatformNoticeBanner extends ConsumerStatefulWidget {
  const PlatformNoticeBanner({super.key});

  @override
  ConsumerState<PlatformNoticeBanner> createState() =>
      _PlatformNoticeBannerState();
}

class _PlatformNoticeBannerState extends ConsumerState<PlatformNoticeBanner> {
  /// Kullanıcı kapattıysa oturum boyunca tekrar gösterme.
  var _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    final capabilities = ref.watch(platformCapabilitiesProvider);
    final notice = capabilities.arpLimitationNotice;
    if (notice == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.cyan.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.cyan,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${capabilities.formFactor.label} sınırlaması',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.cyan,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notice,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.slate400 : AppColors.slate700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            tooltip: 'Kapat',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => setState(() => _dismissed = true),
          ),
        ],
      ),
    );
  }
}
