import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/theme/app_theme.dart';
import 'package:spoonful/presentation/routes/app_router.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/theme_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: SpoonfulApp(),
    ),
  );
}

class SpoonfulApp extends ConsumerWidget {
  const SpoonfulApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Ensure seed initialization & weekly auto-backup check start on launch.
    ref.watch(databaseInitProvider);
    ref.watch(autoBackupCheckProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [
        Locale('fa', 'IR'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
