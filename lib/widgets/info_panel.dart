import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import 'game_panel.dart';
import 'game_value_text.dart';

// Judul bagian dengan keterangan opsional di kanan
class GameSectionTitle extends StatelessWidget {
  const GameSectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final trailingText = trailing;

    return Padding(
      padding: EdgeInsets.only(bottom: r.dp(7)),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: r.sp(20),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (trailingText != null && trailingText.isNotEmpty)
            Text(
              trailingText,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

// Baris label di kiri dan nilai di kanan
class GameInfoRow extends StatelessWidget {
  const GameInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.verticalPadding = 2,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: r.dp(verticalPadding)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: r.sp(14),
              ),
            ),
          ),
          SizedBox(width: r.dp(8)),
          GameValueText(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

// Judul bagian + kartu berisi baris informasi
class GameInfoPanel extends StatelessWidget {
  const GameInfoPanel({
    super.key,
    this.title,
    this.trailing,
    required this.children,
  });

  final String? title;
  final String? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final heading = title;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading != null) GameSectionTitle(heading, trailing: trailing),
        GamePanel(
          padding: EdgeInsets.symmetric(
            horizontal: r.dp(15),
            vertical: r.dp(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
  }
}

// Kontainer pemberitahuan: judul dan pesan di tengah
class GameNoticePanel extends StatelessWidget {
  const GameNoticePanel({
    super.key,
    required this.title,
    required this.message,
    this.footer = const [],
  });

  final String title;
  final String message;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return GamePanel(
      padding: EdgeInsets.symmetric(horizontal: r.dp(14), vertical: r.dp(13)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: r.dp(4)),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: r.sp(14),
              height: 1.35,
            ),
          ),
          ...footer,
        ],
      ),
    );
  }
}