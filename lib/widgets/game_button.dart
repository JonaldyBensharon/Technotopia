import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// warna tombol
// primary: aksi utama
// danger: aksi pembatalan
// accent: aksi sekunder 
enum GameButtonTone { primary, danger, accent }

// Tombol aksi standar yang digunakan pada layar dan kotak dialog
class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.tone = GameButtonTone.primary,
    this.tooltip,
    this.isLoading = false,
  });

  final Widget child;

  // null membuat tombol tidak aktif
  final VoidCallback? onPressed;
  final GameButtonTone tone;
  final String? tooltip;

  // Menampilkan indikator proses dan menonaktifkan tombol
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final (background, foreground) = switch (tone) {
      GameButtonTone.primary => (AppColors.primary, AppColors.onPrimary),
      GameButtonTone.danger => (AppColors.error, AppColors.onPrimary),
      GameButtonTone.accent => (AppColors.coin, AppColors.primary),
    };

    final button = SizedBox(
      height: r.dp(48),
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background.withValues(alpha: 0.4),
          disabledForegroundColor: foreground.withValues(alpha: 0.85),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: r.dp(12)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.dp(12)),
          ),
          textStyle: TextStyle(
            fontSize: r.sp(15),
            fontWeight: FontWeight.w800,
          ),
        ),
        child: isLoading
            ? SizedBox.square(
                dimension: r.dp(20),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              )
            : FittedBox(fit: BoxFit.scaleDown, child: child),
      ),
    );

    final text = tooltip;
    return text == null ? button : Tooltip(message: text, child: button);
  }
}

// Area tombol aksi di bagian bawah layar
// Satu atau dua tombol dengan lebar sama dan jarak atas dan bawah yang seragam
class GameActionBar extends StatelessWidget {
  const GameActionBar({super.key, required this.buttons})
      : assert(buttons.length > 0);

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Padding(
      padding: EdgeInsets.only(top: r.dp(18), bottom: r.dp(20)),
      child: Row(
        children: [
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0) SizedBox(width: r.dp(12)),
            Expanded(child: buttons[i]),
          ],
        ],
      ),
    );
  }
}