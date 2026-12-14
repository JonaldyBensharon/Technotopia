import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'screens/splash_screen.dart';
import 'firebase_options.dart';
import 'repositories/firebase_keeper_auth_repository.dart';
import 'repositories/firestore_game_progress_repository.dart';
import 'repositories/firestore_game_record_repository.dart';
import 'services/keeper_auth_store.dart';
import 'services/game_progress_store.dart';
import 'services/game_history_store.dart';
import 'services/game_audio.dart';
import 'utils/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  KeeperAuthStore.repository = FirebaseKeeperAuthRepository();
  GameProgressStore.repository = FirestoreGameProgressRepository();
  GameHistoryStore.repository = FirestoreGameRecordRepository();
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
          contentTextStyle: TextStyle(
            color: AppColors.onPrimary,
          ),
        ),
        fontFamily: 'Roboto',
      ),
      home: const SplashScreen(),
    );
  }
}