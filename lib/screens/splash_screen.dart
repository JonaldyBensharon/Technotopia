import 'package:flutter/material.dart';

import '../services/game_progress_store.dart';
import '../services/keeper_auth_store.dart';
import '../utils/app_colors.dart';
import 'game_overview_screen.dart';
import 'welcome_screen.dart';

// Splash screen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const Duration displayDuration = Duration(milliseconds: 3000);

  // Samakan warna dengan native splash Android.
  static const Color backgroundColor = AppColors.background;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _resolveInitialScreen();
  }

  Future<void> _resolveInitialScreen() async {
    final destinationFuture = _resolveDestination();
    await Future<void>.delayed(SplashScreen.displayDuration);
    final destination = await destinationFuture;
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => destination,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }

  Future<Widget> _resolveDestination() async {
    try {
      final account = await KeeperAuthStore.currentAccount();
      if (account != null) {
        return GameOverviewScreen.fromProgress(
          account: account,
          savedGame: await GameProgressStore.load(account),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Gagal memulihkan sesi akun: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    return const WelcomeScreen();
  }

  Widget _buildLogoFallback() => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF192B3C),
          borderRadius: BorderRadius.circular(36),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('T', style: TextStyle(
              color: Colors.white, fontSize: 112, height: 0.95,
              fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 12),
            Container(
              width: 66,
              height: 11,
              decoration: BoxDecoration(
                color: AppColors.coin,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final logoSize = MediaQuery.sizeOf(context).width * 0.52;
    return Scaffold(
      backgroundColor: SplashScreen.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: logoSize,
                      height: logoSize,
                      child: Image.asset(
                        'assets/branding/app_icon.png',
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo Technotopia',
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint('Gagal memuat logo Technotopia: $error');
                          return _buildLogoFallback();
                        },
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text('Technotopia', textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.primary, fontSize: 30,
                            fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 28),
                      child: Text('Permainan Simulasi\nPengelolaan Sumber Daya',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary,
                              fontSize: 17, height: 1.35, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 28),
              child: SizedBox(width: 25, height: 25,
                  child: CircularProgressIndicator(strokeWidth: 2.4,
                      color: AppColors.primary)),
            ),
          ],
        ),
      ),
    );
  }
}