import 'package:flutter/material.dart';

import '../services/game_audio.dart';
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

    // Efek klik hanya diputar bila tombol benar-benar aktif
    final VoidCallback? handler = onPressed == null
        ? null
        : () {
            GameAudio.instance.play(GameSfx.click);
            onPressed!();
          };

    final button = SizedBox(
      height: r.dp(48),
      child: FilledButton(
        onPressed: isLoading ? null : handler,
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

// Tombol aksi berikon yang digunakan pada tindakan infrastruktur, penjualan ilegal,
// serta kontrol sesi pengamat
class GameActionButton extends StatelessWidget {
  const GameActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final VoidCallback? handler = onPressed == null
        ? null
        : () {
            GameAudio.instance.play(GameSfx.click);
            onPressed!();
          };
    return SizedBox(
      height: r.dp(46),
      child: FilledButton(
        onPressed: handler,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: AppColors.primary,
          disabledBackgroundColor: color.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.primary.withValues(alpha: 0.7),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: r.dp(10)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.dp(12)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: r.dp(24)),
            SizedBox(width: r.dp(8)),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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

// Dua tombol pilihan dengan desain dasar yang sama di seluruh aplikasi
class GameChoiceBar extends StatelessWidget {
  const GameChoiceBar({
    super.key,
    required this.secondaryLabel,
    required this.onSecondary,
    required this.primaryLabel,
    required this.onPrimary,
    this.isPrimaryLoading = false,
  });

  final String secondaryLabel;
  final VoidCallback? onSecondary;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final bool isPrimaryLoading;

  @override
  Widget build(BuildContext context) {
    return GameActionBar(
      buttons: [
        GameButton(
          tone: GameButtonTone.accent,
          onPressed: onSecondary,
          child: Text(secondaryLabel),
        ),
        GameButton(
          onPressed: onPrimary,
          isLoading: isPrimaryLoading,
          child: Text(primaryLabel),
        ),
      ],
    );
  }
}