import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';

// Pill (kontainer) untuk menampilkan satu nilai singkat, seperti reputasi, koin, timer, dan putaran
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.value,
    this.icon,
    this.iconColor,
    this.minWidth = 0,
    this.height = 32,
    this.iconOnRight = false,
    this.muted = false,
  });

  // Pill reputasi dengan lebar minimal seragam agar nilai antarbaris sejajar
  factory StatPill.reputation(int value) => StatPill(
        value: AppFormatters.number(value),
        icon: Icons.workspace_premium,
        iconColor: AppColors.reputation,
        minWidth: 84,
      );

  // Pill koin dengan lebar minimal seragam agar nilai antarbaris sejajar
  factory StatPill.coin(int value) => StatPill(
        value: AppFormatters.number(value),
        icon: Icons.monetization_on,
        iconColor: AppColors.coin,
        minWidth: 96,
      );

  final String value;
  final IconData? icon;
  final Color? iconColor;

  // Lebar minimal pada ukuran acuan, sebelum dikalikan skala layar
  final double minWidth;
  final double height;
  final bool iconOnRight;

  // Menampilkan nilai dengan warna redup, misalnya timer yang belum aktif
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Container(
      constraints: BoxConstraints(minWidth: r.dp(minWidth)),
      height: r.dp(height),
      padding: EdgeInsets.symmetric(horizontal: r.dp(12)),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(r.dp(20)),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        mainAxisAlignment: icon == null
            ? MainAxisAlignment.center
            : MainAxisAlignment.spaceBetween,
        children: [
          if (icon != null && !iconOnRight) ...[
            Icon(icon, color: iconColor, size: r.dp(20)),
            SizedBox(width: r.dp(10)),
          ],
          Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: muted ? AppColors.textHint : AppColors.textPrimary,
              fontSize: r.sp(13),
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (icon != null && iconOnRight) ...[
            SizedBox(width: r.dp(10)),
            Icon(icon, color: iconColor, size: r.dp(20)),
          ],
        ],
      ),
    );
  }
}
