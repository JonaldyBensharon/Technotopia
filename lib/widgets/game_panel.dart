import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// Kontainer kartu untuk layar sesi permainan
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Container(
      padding: padding ?? EdgeInsets.all(r.dp(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.dp(16)),
        border: Border.all(color: AppColors.outline),
      ),
      child: child,
    );
  }
}
