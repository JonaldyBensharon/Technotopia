import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../services/game_session.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import 'game_button.dart';
import 'game_value_text.dart';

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
  final GameButtonTone tone;
  final T value;
  final bool enabled;
  final String? tooltip;
}

// Kotak dialog validasi
// Mengembalikan nilai tombol yang ditekan atau null bila ditutup dari luar dialog.
Future<T?> showGameDialog<T>(
  BuildContext context, {
  required String title,
  String? message,
  List<GameDialogDetail> details = const [],
  String? note,
  required GameDialogAction<T> leading,
  required GameDialogAction<T> trailing,
  ValueNotifier<bool>? shade,
}) async {
  final dialog = _GameDialog<T>(
    title: title,
    message: message,
    details: details,
    note: note,
    leading: leading,
    trailing: trailing,
  );

  shade?.value = true;
  try {
    return await showGameModal<T>(
      context,
      // Layar sesi sudah diburamkan sendiri melalui shade
      blurBackground: shade == null,
      builder: (_) => dialog,
    );
  } finally {
    shade?.value = false;
  }
}

// Menampilkan dialog di atas latar yang digelapkan dan diburamkan
Future<T?> showGameModal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool blurBackground = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: blurBackground
        ? Colors.black.withValues(alpha: 0.35)
        : Colors.transparent,
    builder: (context) => blurBackground
        ? BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
            child: builder(context),
          )
        : builder(context),
  );
}

// Bingkai dialog: judul di tengah dan isi yang dapat di-scroll,
// sehingga tetap muat saat keyboard terbuka atau layar kecil
class GameDialogCard extends StatelessWidget {
  const GameDialogCard({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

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
              ...children,
            ],
          ),
        ),
      ),
    );
  }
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

    return GameDialogCard(
      title: title,
      children: [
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
                GameValueText(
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
    return GameButton(
      tone: action.tone,
      tooltip: action.tooltip,
      onPressed: action.enabled
          ? () => Navigator.of(context).pop<T>(action.value)
          : null,
      child: action.child,
    );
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

// Dialog konfirmasi keluar dari sesi
Future<void> showLeaveSessionDialog(
  BuildContext context,
  GameSession session, {
  required bool timerRunning,
}) async {
  if (session.dialogOpen.value) return;

  final leave = await showGameDialog<bool>(
    context,
    shade: session.dialogOpen,
    title: 'Apakah Anda yakin ingin keluar?',
    message: timerRunning
        ? 'Timer putaran tetap berjalan selama kotak dialog ini terbuka. '
              'Timer dihentikan setelah Anda keluar.'
        : null,
    leading: const GameDialogAction(
      child: Text('Kembali'),
      tone: GameButtonTone.danger,
      value: true,
    ),
    trailing: const GameDialogAction(
      child: Text('Lanjutkan'),
      tone: GameButtonTone.primary,
      value: false,
    ),
  );
  if (leave == true) session.exitRequested.value = true;
}

// Dialog konfirmasi mengakhiri permainan
// Mengembalikan true hanya bila pemain mengonfirmasi
Future<bool> showEndGameDialog(
  BuildContext context,
  GameSession session,
) async {
  if (session.dialogOpen.value) return false;

  final confirmed = await showGameDialog<bool>(
    context,
    shade: session.dialogOpen,
    title: 'Akhiri permainan?',
    message:
        'Apakah Anda yakin ingin mengakhiri permainan ini?',
    leading: const GameDialogAction(
      child: Text('Batal'),
      tone: GameButtonTone.danger,
      value: false,
    ),
    trailing: const GameDialogAction(
      child: Text('Akhiri'),
      tone: GameButtonTone.primary,
      value: true,
    ),
  );
  return confirmed == true;
}
