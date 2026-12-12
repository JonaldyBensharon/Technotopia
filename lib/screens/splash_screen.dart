import 'package:flutter/material.dart';

import 'welcome_screen.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// Layar pembuka: menampilkan ikon aplikasi dan informasi singkat
// selama beberapa saat sebelum diarahkan ke WelcomeScreen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Durasi tampil sebelum pindah ke layar selamat datang
  static const Duration _displayDuration = Duration(milliseconds: 2500);
  static const Duration _fadeInDuration = Duration(milliseconds: 600);

  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _fadeInDuration);
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.94, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
    _openWelcome();
  }

  // Pindah ke WelcomeScreen dengan pushReplacement agar tombol kembali
  // tidak kembali ke layar pembuka
  Future<void> _openWelcome() async {
    await Future<void>.delayed(_displayDuration);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) =>
            FadeTransition(
          opacity: animation,
          child: const WelcomeScreen(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: r.dp(24)),
              child: Column(
                children: [
                  const Spacer(),
                  _buildBrand(r),
                  const Spacer(),
                  _buildLoading(r),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Ikon aplikasi, nama aplikasi, dan informasi singkat
  Widget _buildBrand(Responsive r) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AppIconMark(r: r),
        SizedBox(height: r.dp(20)),
        Text(
          'Technotopia',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(30),
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        SizedBox(height: r.dp(12)),
        Text(
          'Simulasi pengelolaan sumber daya kota teknologi.\n'
          'Jaga Secret, kelola Koin, dan jaga reputasi sebagai Keeper.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: r.sp(14),
            height: 1.35,
          ),
        ),
      ],
    );
  }

  // Indikator muat dan versi aplikasi di bagian bawah layar
  Widget _buildLoading(Responsive r) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: r.dp(28),
          height: r.dp(28),
          child: const CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primary,
          ),
        ),
        SizedBox(height: r.dp(10)),
        Text(
          'v1.0.0',
          style: TextStyle(
            color: AppColors.textHint,
            fontSize: r.sp(12),
          ),
        ),
      ],
    );
  }
}

// Ikon aplikasi: kotak navy membulat berisi huruf T dan aksen oranye,
// menyerupai logo pada WelcomeScreen
class _AppIconMark extends StatelessWidget {
  const _AppIconMark({required this.r});

  final Responsive r;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: r.dp(110),
      height: r.dp(110),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(r.dp(24)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'T',
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: r.sp(56),
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          SizedBox(height: r.dp(6)),
          Container(
            width: r.dp(36),
            height: r.dp(7),
            decoration: BoxDecoration(
              color: AppColors.coin,
              borderRadius: BorderRadius.circular(r.dp(4)),
            ),
          ),
        ],
      ),
    );
  }
}
