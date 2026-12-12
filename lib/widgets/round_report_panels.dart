import 'package:flutter/material.dart';

import '../models/keeper.dart';
import '../models/round_report.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import 'info_panel.dart';

String _cost(int value) =>
    value == 0 ? '0 Koin' : '-${AppFormatters.number(value)} Koin';

// Panel "Data Operasional" hasil satu putaran
class RoundOperationalPanel extends StatelessWidget {
  const RoundOperationalPanel({
    super.key,
    required this.report,
    required this.player,
    this.selectedSecrets,
    this.withdrawnSecrets,
  });

  final GameRoundReport report;
  final Keeper player;
  final int? selectedSecrets;
  final int? withdrawnSecrets;

  @override
  Widget build(BuildContext context) {
    final selected = selectedSecrets;
    final withdrawn = withdrawnSecrets;
    final netCoins = player.coins - report.playerCoinsStart;
    final reputationChange = player.reputation - report.playerReputationStart;

    return GameInfoPanel(
      title: 'Data Operasional',
      children: [
        GameInfoRow(
          label: 'Pendapatan',
          value: '${AppFormatters.signed(report.playerRevenue)} Koin',
          valueColor: AppColors.forDelta(report.playerRevenue),
        ),
        GameInfoRow(
          label: 'Biaya Operasional',
          value: _cost(report.playerOperationalCost),
          valueColor: report.playerOperationalCost == 0
              ? AppColors.primary
              : AppColors.error,
        ),
        GameInfoRow(
          label: 'Secret Bocor',
          value: '${report.leakedSecrets}',
          valueColor:
              report.leakedSecrets == 0 ? AppColors.primary : AppColors.error,
        ),
        if (selected != null && withdrawn != null) ...[
          GameInfoRow(
            label: 'Secret Ditarik',
            value: '$withdrawn',
            valueColor: withdrawn == 0 ? AppColors.primary : AppColors.error,
          ),
          GameInfoRow(
            label: 'Jumlah Secret',
            value: '${report.playerManagedStart} → $selected',
            valueColor:
                AppColors.forDelta(selected - report.playerManagedStart),
          ),
        ],
        GameInfoRow(
          label: 'Biaya Kompensasi',
          value: _cost(report.playerCompensation),
          valueColor: report.playerCompensation == 0
              ? AppColors.primary
              : AppColors.error,
        ),
        GameInfoRow(
          label: 'Reputasi',
          value: '${report.playerReputationStart} → ${player.reputation}',
          valueColor: AppColors.forDelta(reputationChange),
        ),
        GameInfoRow(
          label: 'Saldo',
          value: '${AppFormatters.number(report.playerCoinsStart)} → '
              '${AppFormatters.number(player.coins)} Koin',
          valueColor: AppColors.forDelta(netCoins),
        ),
      ],
    );
  }
}

// Panel "Statistik Kota" hasil satu putaran
class RoundCityPanel extends StatelessWidget {
  const RoundCityPanel({super.key, required this.report});

  final GameRoundReport report;

  @override
  Widget build(BuildContext context) {
    return GameInfoPanel(
      title: 'Statistik Kota',
      children: [
        GameInfoRow(
          label: 'Total Koin',
          value: '+${AppFormatters.number(report.cityProduction)}',
          valueColor:
              report.cityProduction == 0 ? AppColors.primary : AppColors.success,
        ),
        GameInfoRow(
          label: 'Jumlah Perusahaan',
          value: '${report.activeCompanies}',
        ),
        GameInfoRow(label: 'Jumlah Keeper', value: '${report.activeKeepers}'),
      ],
    );
  }
}