import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/app_settings.dart';
import 'services/game_audio.dart';
import 'utils/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Preferensi dan pra-muat SFX siap sebelum layar pertama tampil
  await AppSettings.instance.load();
  unawaited(GameAudio.instance.warmUp());
  runApp(const TechnotopiaApp());
}

class TechnotopiaApp extends StatelessWidget {
  const TechnotopiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Technotopia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          surface: AppColors.surface,
          error: AppColors.error,
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: AppColors.primary,
          contentTextStyle: TextStyle(color: AppColors.onPrimary),
        ),
        fontFamily: 'Roboto',
      ),
      home: const SplashScreen(),
    );
  }
}
