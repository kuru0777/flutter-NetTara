import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/device_model.dart';
import '../providers/providers.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/network_observation_screen.dart';
import 'screens/settings_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController = ScrollController();
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;

      final scanTypeNotifier = ref.read(scanTypeProvider.notifier);
      final isAdvancedTabNotifier = ref.read(isAdvancedTabProvider.notifier);
      final currentScanType = scanTypeNotifier.state;

      if (_tabController.index == 0) {
        scanTypeNotifier.state = ScanType.simple;
        isAdvancedTabNotifier.state = false;
      } else {
        isAdvancedTabNotifier.state = true;
        if (currentScanType == ScanType.simple) {
          scanTypeNotifier.state = ScanType.advanced;
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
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
        child: Scrollbar(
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
                              ? [
                                const Color(0xFF1E3A8A),
                                const Color(0xFF3B82F6),
                              ]
                              : [
                                const Color(0xFF3B82F6),
                                const Color(0xFF1D4ED8),
                              ],
                    ),
                  ),
                ),
                actions: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      iconSize: 20,
                      tooltip: 'Kılavuz',
                      icon: const Icon(
                        Icons.menu_book_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const GuideScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      iconSize: 20,
                      tooltip: 'Raporu Dışa Aktar',
                      icon: const Icon(
                        Icons.ios_share_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        showExportSheet(
                          context,
                          ref,
                          devices: ref.read(scannedDevicesProvider),
                          scanType: ref.read(scanTypeProvider),
                          networkLabel: ref.read(activeInterfaceProvider)?.cidr,
                        );
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      iconSize: 20,
                      tooltip: 'Tarama Geçmişi',
                      icon: const Icon(
                        Icons.history_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HistoryScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      iconSize: 20,
                      tooltip: 'Ağ Gözlemi',
                      icon: const Icon(
                        Icons.insights_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => const NetworkObservationScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(left: 2, right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      iconSize: 20,
                      tooltip: 'Ayarlar',
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(75),
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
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
        ),
      ),
    );
  }
}
