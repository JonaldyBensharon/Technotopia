import 'package:flutter/material.dart';

import '../services/game_audio.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// Tombol aksi di sisi kanan kepala layar
// Ditampilkan sebagai tombol teks bila muat dan sebagai tombol ikon bila tidak muat
class GameHeaderAction {
  const GameHeaderAction({
    required this.label,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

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
  });

  // null membuat tombol kembali tidak aktif
  final VoidCallback? onBack;
  final String backTooltip;
  final String title;
  final GameHeaderAction? action;

  static double _textWidth(String text, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final buttonSize = r.dp(44);
    final titleStyle = TextStyle(
      color: AppColors.textPrimary,
      fontSize: r.sp(26),
      fontWeight: FontWeight.w800,
      letterSpacing: 0.4,
    );
    final labelStyle = TextStyle(
      fontSize: r.sp(14),
      fontWeight: FontWeight.w800,
    );
    final headerAction = action;
    final scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Sisi kiri dan kanan memiliki lebar sama agar judul tetap di tengah
        var sideWidth = buttonSize;
        var showLabel = false;
        var labelWidth = 0.0;

        if (headerAction != null) {
          labelWidth =
              _textWidth(headerAction.label, labelStyle, scaler) + r.dp(28);
          final titleWidth = _textWidth(title, titleStyle, scaler);
          final spaceBesideTitle =
              (constraints.maxWidth - titleWidth) / 2 - r.dp(8);
          showLabel = labelWidth <= spaceBesideTitle;
          if (showLabel) sideWidth = labelWidth > buttonSize ? labelWidth : buttonSize;
        }

        return Row(
          children: [
            SizedBox(
              width: sideWidth,
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: buttonSize,
                    child: IconButton(
                      onPressed: onBack,
                      tooltip: backTooltip,
                      padding: EdgeInsets.zero,
                      color: AppColors.textPrimary,
                      icon: Icon(Icons.arrow_back, size: r.dp(28)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: titleStyle,
              ),
            ),
            SizedBox(
              width: sideWidth,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (headerAction != null)
                    _buildAction(
                      r,
                      headerAction,
                      labelStyle,
                      showLabel ? labelWidth : r.dp(40),
                      showLabel,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAction(
    Responsive r,
    GameHeaderAction action,
    TextStyle labelStyle,
    double width,
    bool showLabel,
  ) {
    final onPressed = action.onPressed;

    return Tooltip(
      message: action.tooltip,
      child: SizedBox(
        width: width,
        height: r.dp(40),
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
            disabledForegroundColor:
                AppColors.onPrimary.withValues(alpha: 0.85),
            elevation: 0,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            textStyle: labelStyle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.dp(12)),
            ),
          ),
          child: showLabel
              ? Text(action.label, maxLines: 1, softWrap: false)
              : Icon(action.icon, size: r.dp(24)),
        ),
      ),
    );
  }
}