import 'package:flutter/material.dart';

import '../services/app_settings.dart';
import '../utils/app_colors.dart';
import 'welcome_screen.dart';

// Splash screen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const Duration displayDuration = Duration(milliseconds: 5000);

  // Samakan warna dengan native splash Android.
  static const Color backgroundColor = AppColors.background;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _openWelcomeScreen();
  }

  Future<void> _openWelcomeScreen() async {
    await Future.wait<void>([
      Future<void>.delayed(SplashScreen.displayDuration),
      AppSettings.instance.load(),
    ]);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const WelcomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }

  Widget _buildLogoFallback() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF192B3C),
        borderRadius: BorderRadius.circular(36),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'T',
            style: TextStyle(
              color: Colors.white,
              fontSize: 112,
              height: 0.95,
              fontWeight: FontWeight.w800,
            ),
          ),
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
  }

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
                    const Text(
                      'Technotopia',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 28),
                      child: Text(
                        'Permainan Simulasi\n'
                        'Pengelolaan Sumber Daya',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 17,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 28),
              child: SizedBox(
                width: 25,
                height: 25,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
