import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/providers.dart';
import '../../../services/probes/snmp_probe.dart';
import '../../../services/settings_service.dart';
import '../../common/app_colors.dart';
import '../../common/app_styles.dart';
import '../../common/common_widgets.dart';

/// Cihaz türü tespiti ayarları.
///
/// SNMP burada özel olarak ele alınır: varsayılan kapalıdır ve açılmadan
/// önce kullanıcıya ne yaptığı açıkça anlatılır.
class IdentificationCard extends ConsumerStatefulWidget {
  const IdentificationCard({
    super.key,
    required this.settingsService,
    required this.isDark,
  });

  final SettingsService settingsService;
  final bool isDark;

  @override
  ConsumerState<IdentificationCard> createState() => _IdentificationCardState();
}

class _IdentificationCardState extends ConsumerState<IdentificationCard> {
  late bool _identify;
  late bool _onvif;
  late bool _mdns;
  late bool _lldp;
  late bool _snmp;

  @override
  void initState() {
    super.initState();
    _identify = widget.settingsService.getIdentifyDevices();
    _onvif = widget.settingsService.getDiscoverOnvif();
    _mdns = widget.settingsService.getDiscoverMdns();
    _lldp = widget.settingsService.getDiscoverLldp();
    _snmp = widget.settingsService.getQuerySnmp();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonWidgets.sectionHeader(
          title: 'Cihaz Tanımlama',
          icon: Icons.category_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        CommonWidgets.modernCard(
          isDark: isDark,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Cihaz Türünü Tespit Et',
                  style: AppStyles.cardTitle(isDark),
                ),
                subtitle: Text(
                  'Açık portlara bağlanıp cihazın kendini nasıl tanıttığını '
                  'okur. Kamera, switch, yazıcı gibi türleri ayırt eder.',
                  style: AppStyles.cardSubtitle(isDark),
                ),
                value: _identify,
                onChanged: (value) {
                  setState(() => _identify = value);
                  widget.settingsService.setIdentifyDevices(value);
                  ref.invalidate(scanConfigProvider);
                },
              ),

              const Divider(height: 24),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'ONVIF Kamera Keşfi',
                  style: AppStyles.cardTitle(isDark),
                ),
                subtitle: Text(
                  'Kameraların kendilerini model adıyla tanıtmasını sağlar. '
                  'Kamera tespitindeki en güvenilir yöntemdir.',
                  style: AppStyles.cardSubtitle(isDark),
                ),
                value: _onvif,
                // Tanımlama kapalıysa alt seçenekler anlamsız.
                onChanged:
                    _identify
                        ? (value) {
                          setState(() => _onvif = value);
                          widget.settingsService.setDiscoverOnvif(value);
                          ref.invalidate(scanConfigProvider);
                        }
                        : null,
              ),

              const Divider(height: 24),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'mDNS (Bonjour) Keşfi',
                  style: AppStyles.cardTitle(isDark),
                ),
                subtitle: Text(
                  'Yazıcı, AirPlay ve Chromecast gibi cihazların kendi '
                  'ilanlarını dinler. ONVIF gibi pasif ve güvenlidir.',
                  style: AppStyles.cardSubtitle(isDark),
                ),
                value: _mdns,
                onChanged:
                    _identify
                        ? (value) {
                          setState(() => _mdns = value);
                          widget.settingsService.setDiscoverMdns(value);
                          ref.invalidate(scanConfigProvider);
                        }
                        : null,
              ),

              const Divider(height: 24),

              _buildLldpTile(isDark),

              const Divider(height: 24),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SNMP Sorgusu',
                        style: AppStyles.cardTitle(isDark),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Text(
                        'DİKKAT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.amber,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  'Switch marka ve modelini okur. Açmadan önce uyarıyı '
                  'okuyun.',
                  style: AppStyles.cardSubtitle(isDark),
                ),
                value: _snmp,
                onChanged: _identify ? _onSnmpChanged : null,
              ),

              if (_snmp) ...[
                const SizedBox(height: 8),
                _SnmpActiveWarning(isDark: isDark),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// LLDP/CDP L2 komşu keşfi anahtarı. Yalnızca masaüstünde etkin.
  Widget _buildLldpTile(bool isDark) {
    final isDesktop = ref.watch(platformCapabilitiesProvider).isDesktop;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Row(
        children: [
          Expanded(
            child: Text(
              'LLDP/CDP Komşu Keşfi',
              style: AppStyles.cardTitle(isDark),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.5),
              ),
            ),
            child: const Text(
              'MASAÜSTÜ',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      subtitle: Text(
        'Bağlı olduğun yönetilebilir switch/router\'ı LLDP/CDP ile bulup '
        'kesin sınıflandırır. Yavaştır (~45 sn dinler) ve ham paket yakalama '
        'sürücüsü gerektirir (Windows\'ta Npcap).',
        style: AppStyles.cardSubtitle(isDark),
      ),
      value: _lldp && isDesktop,
      onChanged:
          (_identify && isDesktop)
              ? (value) {
                setState(() => _lldp = value);
                widget.settingsService.setDiscoverLldp(value);
                ref.invalidate(scanConfigProvider);
              }
              : null,
    );
  }

  /// SNMP açılmadan önce onay ister; kapatma onaysız yapılır.
  Future<void> _onSnmpChanged(bool value) async {
    if (!value) {
      setState(() => _snmp = false);
      await widget.settingsService.setQuerySnmp(false);
      ref.invalidate(scanConfigProvider);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            icon: const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.amber,
              size: 32,
            ),
            title: const Text('SNMP Sorgusu Açılsın mı?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(SnmpProbe.warningMessage),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Müşteri ağında çalışıyorsanız açmadan önce bilgi verin. '
                    'Alarm üretirse sizin adınıza soruşturma açılabilir.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Anladım, Aç'),
              ),
            ],
          ),
    );

    if (confirmed != true) return;

    setState(() => _snmp = true);
    await widget.settingsService.setQuerySnmp(true);
    ref.invalidate(scanConfigProvider);
  }
}

class _SnmpActiveWarning extends StatelessWidget {
  const _SnmpActiveWarning({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.amber,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'SNMP sorgusu etkin. Taramalar cihazlara "public" community '
              'string\'i ile istek gönderecek.',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.slate400 : AppColors.slate700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
