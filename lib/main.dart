import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ip_scanner_app/providers/providers.dart';
import 'theme/app_theme.dart';
import 'ui/widgets/app_loading_states.dart';
import 'ui/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsServiceProvider);
    final themeModeAsync = ref.watch(themeModeControllerProvider);

    return settingsAsync.when(
      data: (_) {
        return themeModeAsync.when(
          data: (themeMode) => _buildApp(themeMode),
          loading: () => AppLoadingStates.loading,
          error: (err, stack) => AppLoadingStates.themeError(err),
        );
      },
      loading: () => AppLoadingStates.settingsLoading,
      error: (err, stack) => AppLoadingStates.appError(err),
    );
  }

  Widget _buildApp(ThemeMode themeMode) {
    return MaterialApp(
      title: 'NetTara',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
