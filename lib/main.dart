import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'providers/providers.dart';
import 'services/legacy_settings.dart';
import 'theme/app_theme.dart';
import 'ui/design/nt_colors.dart';
import 'ui/design/nt_logo.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LegacySettings.migrate();
  LicenseRegistry.addLicense(bundledLicenses);
  runApp(const ProviderScope(child: MyApp()));
}

/// NetTara'nın, yazı tipinin ve ikon setinin lisansları; Ayarlar > Lisanslar
/// sayfası için.
Stream<LicenseEntry> bundledLicenses() async* {
  yield LicenseEntryWithLineBreaks(const [
    'NetTara',
  ], await rootBundle.loadString('LICENSE'));
  yield LicenseEntryWithLineBreaks(const [
    'Sora',
  ], await rootBundle.loadString('assets/fonts/OFL-Sora.txt'));
  yield LicenseEntryWithLineBreaks(const [
    'Tabler Icons',
  ], await rootBundle.loadString('assets/fonts/LICENSE-tabler.txt'));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsServiceProvider);
    final theme = ref.watch(themeModeControllerProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp(
      title: 'NetTara',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: theme.value ?? ThemeMode.dark,
      locale: locale.value,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Desteklenmeyen sistem dilinde İngilizce açılır; liste sırasına
      // bırakılsaydı ilk dil (en) zaten gelirdi, burada niyet açık yazılı.
      localeResolutionCallback: (system, supported) =>
          supported.any((l) => l.languageCode == system?.languageCode)
          ? Locale(system!.languageCode)
          : const Locale('en'),
      debugShowCheckedModeBanner: false,
      home: switch (settings) {
        AsyncData() => const HomeScreen(),
        AsyncError(:final error) => _StartError(error: error),
        _ => const _Splash(),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: NtColors.of(context).field,
    child: const Center(child: NtLogo(size: 96)),
  );
}

/// Ayar deposu açılamadı: uygulama bundan sonra çalışamaz, sebebi yazılır.
class _StartError extends StatelessWidget {
  const _StartError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SelectableText(
          AppLocalizations.of(context).errorUnexpected('$error'),
        ),
      ),
    ),
  );
}
