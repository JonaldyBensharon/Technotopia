import 'package:flutter/material.dart';

import '../services/game_audio.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// Tombol aksi di sisi kanan kepala layar
class GameHeaderAction {
  const GameHeaderAction({
    required this.label,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  // Tombol menuju layar Statistik
  const GameHeaderAction.statistics({required this.onPressed})
      : label = 'Statistik',
        icon = Icons.bar_chart_rounded,
        tooltip = 'Lihat statistik';

  final String label;
  final IconData icon;
  final String tooltip;

  // null membuat tombol tidak aktif
  final VoidCallback? onPressed;
}

// Kepala layar
class GameHeader extends StatelessWidget {
  const GameHeader({
    super.key,
    required this.onBack,
    required this.backTooltip,
    this.title = 'Technotopia',
    this.action,
  }) : showBackButton = true;

  // Untuk layar yang tidak memiliki tombol kembali pada kepala layar
  const GameHeader.titleOnly({
    super.key,
    required this.title,
    this.action,
  })  : showBackButton = false,
        onBack = null,
        backTooltip = '';

  // Batas pembesaran teks agar judul dan tombol tetap muat dalam satu baris
  static const double _maxTextScale = 1.2;

  final bool showBackButton;

  // null membuat tombol kembali tidak aktif
  final VoidCallback? onBack;
  final String backTooltip;
  final String title;
  final GameHeaderAction? action;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final headerAction = action;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: SizedBox(
        height: r.dp(48),
        child: Row(
          children: [
            if (showBackButton) ...[
              SizedBox.square(
                dimension: r.dp(44),
                child: IconButton(
                  onPressed: onBack,
                  tooltip: backTooltip,
                  padding: EdgeInsets.zero,
                  color: AppColors.textPrimary,
                  icon: Icon(Icons.arrow_back, size: r.dp(28)),
                ),
              ),
              SizedBox(width: r.dp(8)),
            ],
            Expanded(
              // Judul hanya diperkecil bila ruangnya tidak cukup
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: r.sp(22),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
            if (headerAction != null) ...[
              SizedBox(width: r.dp(12)),
              _HeaderActionButton(headerAction),
            ],
          ],
        ),
      ),
    );
  }
}

// Tombol berbentuk pill berisi ikon dan label
class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton(this.action);

  final GameHeaderAction action;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final onPressed = action.onPressed;

    return Tooltip(
      message: action.tooltip,
      child: FilledButton(
        onPressed: onPressed == null
            ? null
            : () {
                GameAudio.instance.play(GameSfx.click);
                onPressed();
              },
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.onPrimary.withValues(alpha: 0.85),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: r.dp(16)),
          minimumSize: Size(r.dp(108), r.dp(40)),
          visualDensity: VisualDensity.standard,
          shape: const StadiumBorder(),
          textStyle: TextStyle(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              action.icon,
              size: r.dp(18),
              color: onPressed == null ? null : AppColors.coin,
            ),
            SizedBox(width: r.dp(6)),
            Text(action.label, maxLines: 1, softWrap: false),
          ],
        ),
      ),
    );
  }
}