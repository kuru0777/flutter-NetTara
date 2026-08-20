import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/providers.dart';
import '../../common/app_colors.dart';
import '../../common/app_styles.dart';
import '../../common/common_widgets.dart';

class ThemeSettingsCard extends ConsumerWidget {
  const ThemeSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeModeAsync = ref.watch(themeModeControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonWidgets.sectionHeader(
          title: 'Görünüm Ayarları',
          icon: Icons.palette_rounded,
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        themeModeAsync.when(
          data: (themeMode) => _buildThemeOptions(themeMode, isDark, ref),
          loading: () => CommonWidgets.loadingCard(isDark),
          error:
              (err, stack) =>
                  CommonWidgets.errorCard('Tema ayarları yüklenemedi.', isDark),
        ),
      ],
    );
  }

  Widget _buildThemeOptions(ThemeMode themeMode, bool isDark, WidgetRef ref) {
    final themes = [
      {
        'title': 'Açık Tema',
        'subtitle': 'Her zaman açık tema kullan',
        'icon': Icons.light_mode_rounded,
        'value': ThemeMode.light,
        'color': AppColors.amber,
      },
      {
        'title': 'Koyu Tema',
        'subtitle': 'Her zaman koyu tema kullan',
        'icon': Icons.dark_mode_rounded,
        'value': ThemeMode.dark,
        'color': AppColors.purple,
      },
      {
        'title': 'Sistem Varsayılanı',
        'subtitle': 'Cihaz ayarlarını takip et',
        'icon': Icons.auto_mode_rounded,
        'value': ThemeMode.system,
        'color': AppColors.emerald,
      },
    ];

    return CommonWidgets.modernCard(
      isDark: isDark,
      padding: const EdgeInsets.all(4),
      child: RadioGroup<ThemeMode>(
        groupValue: themeMode,
        onChanged: (ThemeMode? value) {
          if (value != null) {
            ref.read(themeModeControllerProvider.notifier).setThemeMode(value);
          }
        },
        child: Column(
          children:
              themes.map<Widget>((theme) {
                final isSelected = themeMode == theme['value'];
                return Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color:
                        isSelected
                            ? (theme['color'] as Color).withValues(alpha: 0.1)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        isSelected
                            ? Border.all(
                              color: theme['color'] as Color,
                              width: 2,
                            )
                            : null,
                  ),
                  child: RadioListTile<ThemeMode>(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    title: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: AppStyles.iconContainer(
                            theme['color'] as Color,
                          ),
                          child: Icon(
                            theme['icon'] as IconData,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                theme['title'] as String,
                                style: AppStyles.cardTitle(isDark),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                theme['subtitle'] as String,
                                style: AppStyles.cardSubtitle(isDark),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    value: theme['value'] as ThemeMode,
                    activeColor: theme['color'] as Color,
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
        ),
      ),
    );
  }
}
