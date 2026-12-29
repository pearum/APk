import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:capedit_pro/features/home/home_page.dart';
import 'package:capedit_pro/features/onboarding/onboarding_page.dart';
import 'package:capedit_pro/services/storage/app_preferences.dart';
import 'package:capedit_pro/services/storage/project_storage_service.dart';
import 'package:capedit_pro/features/ai/ai_module.dart';
import 'package:capedit_pro/shared/themes/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Color(0xFF1A1A2E),
    ),
  );

  await AppPreferences.instance.init();
  await ProjectStorageService.instance.init();
  await AIModule().initializeFromStorage();

  final shouldShowOnboarding =
      !await AppPreferences.instance.getHasCompletedOnboarding();

  runApp(
    ProviderScope(
      child: CapEditApp(shouldShowOnboarding: shouldShowOnboarding),
    ),
  );
}

class CapEditApp extends ConsumerWidget {
  final bool shouldShowOnboarding;

  const CapEditApp({super.key, required this.shouldShowOnboarding});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'CapEdit Pro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: shouldShowOnboarding ? const OnboardingPage() : const HomePage(),
    );
  }
}
