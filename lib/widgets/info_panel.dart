import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import 'game_panel.dart';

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
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: r.sp(20),
                fontWeight: FontWeight.w800,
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
          Text(
            value,
            textAlign: TextAlign.right,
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

// Judul bagian + kartu berisi baris informasi (desain dasar layar overview)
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