import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/features/onboarding/data/onboarding_provider.dart';
import 'package:humint/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android only: portrait locked
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Edge-to-edge transparent system bars
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  // Check onboarding status
  final prefs = await SharedPreferences.getInstance();
  final isCompleted = prefs.getBool(kOnboardingCompleteKey) ?? false;
  final initialLocation = isCompleted ? AppRoutes.home : AppRoutes.onboarding;

  runApp(
    ProviderScope(
      child: HumintApp(initialLocation: initialLocation),
    ),
  );
}

/// The root Humint application widget.
class HumintApp extends ConsumerWidget {
  const HumintApp({super.key, this.initialLocation = AppRoutes.home});

  final String initialLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Humint',
      debugShowCheckedModeBanner: false,
      routerConfig: createAppRouter(initialLocation: initialLocation),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: const Locale('id', 'ID'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
