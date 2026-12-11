import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// Kepala layar
class GameHeader extends StatelessWidget {
  const GameHeader({
    super.key,
    required this.onBack,
    required this.backTooltip,
    this.title = 'Technotopia',
  });

  // null membuat tombol kembali tidak aktif
  final VoidCallback? onBack;
  final String backTooltip;
  final String title;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final buttonSize = r.dp(44);

    return Row(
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
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: r.sp(26),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ),
        SizedBox(width: buttonSize),
      ],
    );
  }
}