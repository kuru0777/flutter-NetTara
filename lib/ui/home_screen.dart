import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/labels.dart';
import '../providers/providers.dart';
import '../providers/watch_provider.dart';
import 'design/nt_colors.dart';
import 'design/nt_icons.dart';
import 'design/nt_logo.dart';
import 'design/nt_text.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/topology_screen.dart';

/// Menüdeki bölümler; sıra [navIndexProvider] değeridir.
abstract final class NavTab {
  static const scan = 0;
  static const map = 1;
  static const history = 2;
  static const guide = 3;
  static const settings = 4;
}

/// Uygulamanın kabuğu: telefonda alt menü, geniş ekranda yan menü.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  /// Bu genişlikten sonra yan menü ve iki sütunlu tarama ekranı gelir.
  static const wideBreakpoint = 1000.0;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Açılmış bölümler; bir bölüm ilk açılana kadar kurulmaz, sonra durumunu
  /// (kaydırma yeri, arama) korur.
  final _opened = {NavTab.scan};

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final index = ref.watch(navIndexProvider);
    _opened.add(index);

    // Düzenli tarama hangi bölüm açık olursa olsun işlesin.
    ref.watch(watchProvider.select((w) => w.minutes));

    final wide = MediaQuery.sizeOf(context).width >= HomeScreen.wideBreakpoint;
    void select(int i) => ref.read(navIndexProvider.notifier).set(i);

    final pages = IndexedStack(
      index: index,
      sizing: StackFit.expand,
      children: [
        for (var i = 0; i < 5; i++)
          if (!_opened.contains(i))
            const SizedBox.shrink()
          else
            switch (i) {
              NavTab.scan => ScanScreen(wide: wide),
              NavTab.map => const TopologyScreen(),
              NavTab.history => const HistoryScreen(),
              NavTab.guide => const GuideScreen(),
              _ => const SettingsScreen(),
            },
      ],
    );

    return PopScope(
      canPop: index == NavTab.scan,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(NavTab.scan);
      },
      child: Scaffold(
        backgroundColor: c.page,
        body: wide
            ? Row(
                children: [
                  _Rail(index: index, onSelected: select),
                  Expanded(child: pages),
                ],
              )
            : pages,
        bottomNavigationBar: wide
            ? null
            : _BottomBar(index: index, onSelected: select),
      ),
    );
  }
}

List<(IconData, String)> _items(AppLocalizations t) => [
  (NtIcons.network, t.navScan),
  (NtIcons.map, t.navMap),
  (NtIcons.history, t.navHistory),
  (NtIcons.guide, t.navGuide),
  (NtIcons.settings, t.navSettings),
];

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final items = _items(AppLocalizations.of(context));
    return Material(
      color: c.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: [
                for (final (i, (icon, label)) in items.indexed)
                  Expanded(
                    child: _NavItem(
                      icon: icon,
                      label: label,
                      selected: i == index,
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final items = _items(AppLocalizations.of(context));
    return Material(
      color: c.surface,
      child: Container(
        width: 96,
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          right: false,
          child: Column(
            children: [
              const SizedBox(height: 18),
              const NtLogo(size: 40, onSurface: true),
              const SizedBox(height: 22),
              for (final (i, (icon, label)) in items.indexed)
                SizedBox(
                  height: 74,
                  child: _NavItem(
                    icon: icon,
                    label: label,
                    selected: i == index,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? c.accent : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                icon,
                size: 24,
                color: selected ? c.onAccent : c.textSoft,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.2),
              style: NtText.label.copyWith(
                fontSize: 13,
                color: selected ? c.text : c.textSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
