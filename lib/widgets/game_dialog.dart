import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';

enum GameDialogTone { danger, primary }

// Satu baris informasi pada kotak rincian dialog
class GameDialogDetail {
  const GameDialogDetail({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;
}

// Tombol dialog
class GameDialogAction<T> {
  const GameDialogAction({
    required this.child,
    required this.tone,
    required this.value,
    this.enabled = true,
    this.tooltip,
  });

  final Widget child;
  final GameDialogTone tone;
  final T value;
  final bool enabled;
  final String? tooltip;
}

// Kotak dialog validasi dengan latar belakang yang diburamkan dan digelapkan.
// Mengembalikan nilai tombol yang ditekan atau null bila ditutup dari luar dialog.
Future<T?> showGameDialog<T>(
  BuildContext context, {
  required String title,
  String? message,
  List<GameDialogDetail> details = const [],
  String? note,
  required GameDialogAction<T> leading,
  required GameDialogAction<T> trailing,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    builder: (_) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
      child: _GameDialog<T>(
        title: title,
        message: message,
        details: details,
        note: note,
        leading: leading,
        trailing: trailing,
      ),
    ),
  );
}

class _GameDialog<T> extends StatelessWidget {
  const _GameDialog({
    required this.title,
    required this.message,
    required this.details,
    required this.note,
    required this.leading,
    required this.trailing,
  });

  final String title;
  final String? message;
  final List<GameDialogDetail> details;
  final String? note;
  final GameDialogAction<T> leading;
  final GameDialogAction<T> trailing;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.all(r.dp(20)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.dp(20)),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: r.dp(360)),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(r.dp(20), r.dp(22), r.dp(20), r.dp(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: r.sp(20),
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (message != null) ...[
                SizedBox(height: r.dp(8)),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: r.sp(14),
                    height: 1.4,
                  ),
                ),
              ],
              if (details.isNotEmpty) ...[
                SizedBox(height: r.dp(16)),
                _buildDetails(r),
              ],
              if (note != null) ...[
                SizedBox(height: r.dp(10)),
                Text(
                  note!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              SizedBox(height: r.dp(22)),
              Row(
                children: [
                  Expanded(child: _DialogButton<T>(action: leading)),
                  SizedBox(width: r.dp(12)),
                  Expanded(child: _DialogButton<T>(action: trailing)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetails(Responsive r) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.dp(14), vertical: r.dp(12)),
      decoration: BoxDecoration(
        color: AppColors.mutedSurface,
        borderRadius: BorderRadius.circular(r.dp(12)),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        children: [
          for (var i = 0; i < details.length; i++) ...[
            if (i > 0) SizedBox(height: r.dp(8)),
            Row(
              children: [
                Expanded(
                  child: Text(
                    details[i].label,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(width: r.dp(8)),
                Text(
                  details[i].value,
                  style: TextStyle(
                    color: details[i].valueColor ?? AppColors.textPrimary,
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DialogButton<T> extends StatelessWidget {
  const _DialogButton({required this.action});

  final GameDialogAction<T> action;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final color = switch (action.tone) {
      GameDialogTone.danger => AppColors.error,
      GameDialogTone.primary => AppColors.primary,
    };

    final button = SizedBox(
      height: r.dp(48),
      child: FilledButton(
        onPressed: action.enabled
            ? () => Navigator.of(context).pop<T>(action.value)
            : null,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: color.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.onPrimary.withValues(alpha: 0.85),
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
        child: FittedBox(fit: BoxFit.scaleDown, child: action.child),
      ),
    );

    final tooltip = action.tooltip;
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

// Isi tombol konfirmasi transaksi: ikon aksi, jumlah koin, dan ikon koin
class GameDialogCoinLabel extends StatelessWidget {
  const GameDialogCoinLabel({
    super.key,
    required this.icon,
    required this.amount,
  });

  final IconData icon;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: r.dp(22)),
        SizedBox(width: r.dp(8)),
        Text(
          amount,
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        ),
        SizedBox(width: r.dp(6)),
        Icon(Icons.monetization_on, size: r.dp(22), color: AppColors.coin),
      ],
    );
  }
}