import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import 'game_button.dart';
import 'game_dialog.dart';

// Dialog dan pesan untuk aksi sesi persiapan
const IconData upgradeActionIcon = Icons.keyboard_double_arrow_up;
const IconData _illegalSaleIcon = Icons.currency_exchange;

const GameDialogAction<bool> _cancelAction = GameDialogAction(
  child: Text('Batal'),
  tone: GameButtonTone.danger,
  value: false,
);

String actionBlockMessage(ActionBlock block) => switch (block) {
      ActionBlock.keeperInactive => 'Keeper sudah berhenti beroperasi.',
      ActionBlock.maxInfrastructureLevel =>
        'Infrastruktur sudah mencapai level maksimal.',
      ActionBlock.upgradedThisRound =>
        'Peningkatan hanya dapat dilakukan satu kali setiap putaran.',
      ActionBlock.insufficientCoins => 'Koin tidak mencukupi.',
      ActionBlock.noManagedSecret =>
        'Diperlukan minimal satu Secret untuk melakukan penjualan ilegal.',
      ActionBlock.soldThisRound =>
        'Penjualan ilegal hanya dapat dilakukan satu kali setiap putaran.',
    };

Future<bool?> showUpgradeDialog(
  BuildContext context, {
  required InfrastructureUpgradeQuote quote,
  required bool canAfford,
  required ValueNotifier<bool> shade,
}) {
  return showGameDialog<bool>(
    context,
    shade: shade,
    title: 'Tingkatkan Infrastruktur?',
    details: [
      GameDialogDetail(
        label: 'Kapasitas Secret',
        value: '${quote.currentCapacity} → ${quote.nextCapacity}',
        valueColor: AppColors.success,
      ),
      GameDialogDetail(
        label: 'Reputasi',
        value: '+${quote.reputationBonus}',
        valueColor: AppColors.success,
      ),
    ],
    note: canAfford
        ? null
        : actionBlockMessage(ActionBlock.insufficientCoins),
    leading: _cancelAction,
    trailing: GameDialogAction(
      child: GameDialogCoinLabel(
        icon: upgradeActionIcon,
        amount: '-${AppFormatters.number(quote.cost)}',
      ),
      tone: GameButtonTone.primary,
      value: true,
      enabled: canAfford,
      tooltip: 'Bayar ${AppFormatters.number(quote.cost)} Koin',
    ),
  );
}

Future<bool?> showIllegalSaleDialog(
  BuildContext context, {
  required IllegalSaleQuote quote,
  required ValueNotifier<bool> shade,
}) {
  return showGameDialog<bool>(
    context,
    shade: shade,
    title: 'Jual Secret secara Ilegal?',
    details: [
      GameDialogDetail(
        label: 'Risiko Kebocoran',
        value: '${AppFormatters.percent(quote.currentRisk)} → '
            '${AppFormatters.percent(quote.nextRisk)}',
        valueColor: AppColors.error,
      ),
    ],
    leading: _cancelAction,
    trailing: GameDialogAction(
      child: GameDialogCoinLabel(
        icon: _illegalSaleIcon,
        amount: '+${AppFormatters.number(quote.reward)}',
      ),
      tone: GameButtonTone.primary,
      value: true,
      tooltip: 'Terima ${AppFormatters.number(quote.reward)} Koin',
    ),
  );
}