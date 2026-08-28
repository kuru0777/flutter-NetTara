import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/device_model.dart';
import '../models/scan_progress.dart';
import '../providers/providers.dart';
import 'common/app_colors.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/network_observation_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/topology_screen.dart';
import 'widgets/device_list_view.dart';
import 'widgets/export_button.dart';
import 'widgets/network_change_banner.dart';
import 'widgets/platform_notice_banner.dart';
import 'widgets/scan_controls.dart';
import 'widgets/scan_summary_card.dart';
import 'widgets/network_stats_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late ScrollController _scrollController;
  // Masaüstü kabuğunun sol paneli ayrı bir CustomScrollView kullandığından
  // kendi denetleyicisini alır (aynı denetleyici iki kayan görünüme bağlanamaz).
  late ScrollController _desktopScrollController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController = ScrollController();
    _desktopScrollController = ScrollController();
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;

      final scanTypeNotifier = ref.read(scanTypeProvider.notifier);
      final isAdvancedTabNotifier = ref.read(isAdvancedTabProvider.notifier);
      final currentScanType = ref.read(scanTypeProvider);

      if (_tabController.index == 0) {
        scanTypeNotifier.set(ScanType.simple);
        isAdvancedTabNotifier.set(false);
      } else {
        isAdvancedTabNotifier.set(true);
        if (currentScanType == ScanType.simple) {
          scanTypeNotifier.set(ScanType.advanced);
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    _desktopScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors:
                isDark
                    ? [Colors.grey[900]!, Colors.grey[800]!]
                    : [Colors.grey[50]!, Colors.white],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Geniş masaüstü pencerelerinde iki panelli kabuk; telefon/dar
            // pencerede tek sütun kaydırılan mobil düzen.
            if (constraints.maxWidth >= kMasterDetailBreakpoint) {
              return _buildDesktop(context, isDark);
            }
            return _buildMobile(context, isDark);
          },
        ),
      ),
    );
  }

  /// Telefon ve dar pencere düzeni: tek sütun, üstte açılıp daralan
  /// SliverAppBar (marka başlığı + sekmeler + aksiyon ikonları).
  Widget _buildMobile(BuildContext context, bool isDark) {
    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      trackVisibility: true,
      thickness: 8.0,
      radius: const Radius.circular(4),
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverAppBar(
            // Daraltılmış yükseklik = toolbar (56) + TabBar bottom (75) =
            // 131. expandedHeight bundan küçük olursa başlık daraltılınca
            // TabBar'ın üstüne biner; üstte biraz boşluk için 150.
            expandedHeight: 150,
            floating: true,
            pinned: true,
            snap: true,
            elevation: 0,
            title: Text(
              'NetTara',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.2,
              ),
            ),
            centerTitle: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors:
                      isDark
                          ? [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)]
                          : [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)],
                ),
              ),
            ),
            actions: _appBarActions(context),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(75),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  padding: const EdgeInsets.all(4),
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  labelColor: const Color(0xFF1D4ED8),
                  unselectedLabelColor: Colors.white.withValues(alpha: 0.9),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  indicatorPadding: const EdgeInsets.all(2),
                  indicatorSize: TabBarIndicatorSize.tab,
                  tabs: const [
                    Tab(
                      height: 45,
                      icon: Icon(Icons.wifi_rounded, size: 16),
                      text: "Basit Tarama",
                    ),
                    Tab(
                      height: 45,
                      icon: Icon(Icons.radar_rounded, size: 16),
                      text: "Gelişmiş Tarama",
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: NetworkStatsCard()),
          const SliverToBoxAdapter(child: PlatformNoticeBanner()),
          const SliverToBoxAdapter(child: ScanSummaryCard()),
          const SliverToBoxAdapter(child: NetworkChangeBanner()),
          const SliverToBoxAdapter(child: ScanControls()),
          const DeviceListView(),
        ],
      ),
    );
  }

  /// Masaüstü kabuğu: üstte kompakt sabit bar, altta iki panel (sol: istatistik
  /// + kontrol + seçilebilir cihaz listesi, kendi içinde kaydırılır; sağ: kalıcı
  /// detay paneli). Detayı kaydırılan başlık yığınının ardındaki bir sliver
  /// yerine sabit yükseklikli panele koymak, panelin ekranı doğru doldurmasını
  /// sağlar.
  Widget _buildDesktop(BuildContext context, bool isDark) {
    return Column(
      children: [
        _desktopTopBar(context, isDark),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 62,
                child: Scrollbar(
                  controller: _desktopScrollController,
                  thumbVisibility: true,
                  child: CustomScrollView(
                    controller: _desktopScrollController,
                    slivers: const [
                      // Masaüstünde hacimli mobil kartlar yerine ince şeritler
                      // (mockup B): istatistik şeridi + tarama şeridi.
                      SliverToBoxAdapter(child: _DesktopStatBar()),
                      SliverToBoxAdapter(child: _DesktopScanBar()),
                      SliverToBoxAdapter(child: PlatformNoticeBanner()),
                      DeviceListView(masterDetailMode: true),
                    ],
                  ),
                ),
              ),
              VerticalDivider(
                width: 1,
                color:
                    isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : AppColors.slate400.withValues(alpha: 0.25),
              ),
              const Expanded(flex: 38, child: DeviceDetailPane()),
            ],
          ),
        ),
      ],
    );
  }

  /// Masaüstü üst barı: marka + kompakt sekmeler + aksiyon ikonları.
  Widget _desktopTopBar(BuildContext context, bool isDark) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              isDark
                  ? [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)]
                  : [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)],
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.radar_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          const Text(
            'NetTara',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 28),
          SizedBox(width: 300, child: _desktopTabPill()),
          const Spacer(),
          ..._appBarActions(context, boxed: false),
        ],
      ),
    );
  }

  /// Üst bardaki kompakt "Basit / Gelişmiş" sekme hapı.
  Widget _desktopTabPill() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: TabBar(
        controller: _tabController,
        padding: const EdgeInsets.all(4),
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(2),
        dividerColor: Colors.transparent,
        labelColor: const Color(0xFF1D4ED8),
        unselectedLabelColor: Colors.white.withValues(alpha: 0.9),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
        tabs: const [
          Tab(height: 34, text: 'Basit'),
          Tab(height: 34, text: 'Gelişmiş'),
        ],
      ),
    );
  }

  /// SliverAppBar ve masaüstü üst barının ortak aksiyon ikonları.
  ///
  /// [boxed] true iken (telefon) ikonlar yarı saydam kutu içinde; false iken
  /// (masaüstü) sade beyaz ikon — daha yerlisi bir araç çubuğu görünümü.
  List<Widget> _appBarActions(BuildContext context, {bool boxed = true}) {
    Widget btn({
      required IconData icon,
      required String tooltip,
      required VoidCallback onPressed,
    }) {
      final button = IconButton(
        iconSize: 20,
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white),
        onPressed: onPressed,
      );
      if (!boxed) return button;
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: button,
      );
    }

    return [
      btn(
        icon: Icons.menu_book_rounded,
        tooltip: 'Kılavuz',
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const GuideScreen()),
            ),
      ),
      btn(
        icon: Icons.ios_share_rounded,
        tooltip: 'Raporu Dışa Aktar',
        onPressed:
            () => showExportSheet(
              context,
              ref,
              devices: ref.read(scannedDevicesProvider),
              scanType: ref.read(scanTypeProvider),
              networkLabel: ref.read(activeInterfaceProvider)?.cidr,
            ),
      ),
      btn(
        icon: Icons.history_rounded,
        tooltip: 'Tarama Geçmişi',
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const HistoryScreen()),
            ),
      ),
      btn(
        icon: Icons.insights_rounded,
        tooltip: 'Ağ Gözlemi',
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const NetworkObservationScreen(),
              ),
            ),
      ),
      btn(
        icon: Icons.account_tree_rounded,
        tooltip: 'Ağ Haritası',
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const TopologyScreen()),
            ),
      ),
      btn(
        icon: Icons.settings_rounded,
        tooltip: 'Ayarlar',
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            ),
      ),
    ];
  }
}

/// Masaüstü şeritlerinin ortak ince alt çizgisi (mockup B kenarlığı #E2E8F0).
Color _shellBorder(bool isDark) =>
    isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);

/// Masaüstü sol panelin üstündeki ince istatistik şeridi — mobil
/// [NetworkStatsCard]'ın (4 dev gradyan tile) masaüstü karşılığı.
class _DesktopStatBar extends ConsumerWidget {
  const _DesktopStatBar();

  static final _timeFormat = DateFormat('dd.MM HH:mm');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(networkStatsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? AppColors.slate400 : AppColors.slate600;
    final valueColor = isDark ? Colors.white : AppColors.slate900;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 11, 18, 11),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        border: Border(bottom: BorderSide(color: _shellBorder(isDark))),
      ),
      child: Row(
        children: [
          _stat(stats.totalDevices.toString(), 'cihaz', valueColor, labelColor),
          const SizedBox(width: 18),
          _stat(
            stats.onlineDevices.toString(),
            'çevrimiçi',
            AppColors.emerald,
            labelColor,
          ),
          const SizedBox(width: 18),
          _stat(
            stats.riskyDevices.toString(),
            'riskli',
            stats.riskyDevices > 0 ? AppColors.red : valueColor,
            labelColor,
          ),
          const SizedBox(width: 18),
          _stat(
            stats.newDevices.toString(),
            'yeni',
            stats.newDevices > 0 ? AppColors.amber : valueColor,
            labelColor,
          ),
          const Spacer(),
          if (stats.lastScan != null)
            Text(
              'Son tarama: ${_timeFormat.format(stats.lastScan!)}',
              style: TextStyle(fontSize: 12, color: labelColor),
            ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, Color valueColor, Color labelColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 12, color: labelColor)),
      ],
    );
  }
}

/// Masaüstü sol panelin ince tarama şeridi — mobil [ScanControls]'ın (dev mavi
/// buton kartı) masaüstü karşılığı: hedef özeti + kompakt "Tara" düğmesi;
/// tarama sürerken ilerleme çubuğu + durdur.
class _DesktopScanBar extends ConsumerWidget {
  const _DesktopScanBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(scanControllerProvider);
    final isAdvancedTab = ref.watch(isAdvancedTabProvider);
    final scanType = ref.watch(scanTypeProvider);
    final config = ref.watch(scanConfigProvider);
    final iface = ref.watch(activeInterfaceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? AppColors.slate400 : AppColors.slate600;

    final Widget child;
    if (progress.phase.isRunning) {
      child = Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        progress.phase.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                    ),
                    Text(
                      '%${progress.percent}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value:
                        progress.phase == ScanPhase.preparing
                            ? null
                            : progress.fraction,
                    minHeight: 6,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          OutlinedButton.icon(
            onPressed: () => ref.read(scanControllerProvider.notifier).cancel(),
            icon: const Icon(
              Icons.stop_rounded,
              size: 18,
              color: AppColors.red,
            ),
            label: const Text(
              'Durdur',
              style: TextStyle(
                color: AppColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.red),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      );
    } else {
      final failed =
          progress.phase == ScanPhase.failed && progress.error != null;
      final hostCount = config?.totalHosts;
      final String targetText;
      if (hostCount == null || hostCount == 0) {
        targetText = 'Taranacak ağ belirlenemedi';
      } else if (iface != null) {
        targetText = '${iface.name} · $hostCount adres taranacak';
      } else {
        targetText = '$hostCount adres taranacak';
      }

      child = Row(
        children: [
          Icon(
            failed ? Icons.error_outline_rounded : Icons.lan_rounded,
            size: 16,
            color: failed ? AppColors.red : labelColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              failed ? progress.error! : targetText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: failed ? AppColors.red : labelColor,
              ),
            ),
          ),
          if (isAdvancedTab) ...[
            IconButton(
              iconSize: 20,
              tooltip:
                  scanType == ScanType.extreme
                      ? 'Port taraması açık'
                      : 'Port taraması kapalı',
              onPressed:
                  () => ref
                      .read(scanTypeProvider.notifier)
                      .set(
                        scanType == ScanType.extreme
                            ? ScanType.advanced
                            : ScanType.extreme,
                      ),
              icon: Icon(
                Icons.tune_rounded,
                color:
                    scanType == ScanType.extreme
                        ? AppColors.purple
                        : labelColor,
              ),
            ),
            const SizedBox(width: 2),
          ],
          ElevatedButton.icon(
            onPressed: () => ref.read(scanControllerProvider.notifier).start(),
            icon: const Icon(Icons.radar_rounded, size: 18),
            label: const Text('Tara'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        border: Border(bottom: BorderSide(color: _shellBorder(isDark))),
      ),
      child: child,
    );
  }
}
