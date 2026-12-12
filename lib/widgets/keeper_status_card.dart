import 'package:flutter/material.dart';

import '../models/keeper.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import 'game_panel.dart';
import 'info_panel.dart';
import 'stat_pill.dart';

// Kondisi lengkap satu Keeper
// Dipakai untuk Keeper pemain dan untuk Keeper NPC pada mode pengamat
class KeeperStatusCard extends StatelessWidget {
  const KeeperStatusCard({
    super.key,
    required this.keeper,
    this.showPrice = false,
  });

  final Keeper keeper;

  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          keeper.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(18),
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: r.dp(6)),
        GamePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  StatPill.reputation(keeper.reputation),
                  const Spacer(),
                  StatPill.coin(keeper.coins),
                ],
              ),
              SizedBox(height: r.dp(12)),
              GameInfoRow(
                label: 'Kapasitas Secret',
                value: '${keeper.managedSecrets}/${keeper.capacity}',
                verticalPadding: 0,
              ),
              SizedBox(height: r.dp(6)),
              ClipRRect(
                borderRadius: BorderRadius.circular(r.dp(20)),
                child: LinearProgressIndicator(
                  value: keeper.capacityUsage,
                  minHeight: r.dp(8),
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.capacityBlue,
                  ),
                ),
              ),
              SizedBox(height: r.dp(12)),
              GameInfoRow(
                label: 'Biaya Operasional',
                value: '${AppFormatters.number(keeper.operationalCost)} Koin',
                verticalPadding: 3,
              ),
              GameInfoRow(
                label: 'Risiko Kebocoran',
                value: AppFormatters.percent(keeper.leakRisk),
                verticalPadding: 3,
              ),
              if (showPrice)
                GameInfoRow(
                  label: 'Harga Pengelolaan Secret',
                  value: '${AppFormatters.number(keeper.activePrice)} Koin',
                  verticalPadding: 3,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// Ringkasan satu baris Keeper pesaing
class KeeperSummaryCard extends StatelessWidget {
  const KeeperSummaryCard({super.key, required this.keeper});

  final Keeper keeper;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Opacity(
      // Keeper yang tereliminasi tetap ditampilkan, tetapi dibuat pudar
      opacity: keeper.isActive ? 1.0 : 0.38,
      child: GamePanel(
        padding: EdgeInsets.symmetric(
          horizontal: r.dp(16),
          vertical: r.dp(7),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                keeper.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            StatPill.reputation(keeper.reputation),
            SizedBox(width: r.dp(8)),
            StatPill.coin(keeper.coins),
          ],
        ),
      ),
    );
  }
}