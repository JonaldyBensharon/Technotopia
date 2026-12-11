import 'dart:math';

import '../models/keeper.dart';
import 'game_config.dart';
import 'game_state.dart';

// Perilaku Keeper NPC (Altos dan Prion)
// Hanya memakai API publik GameState sehingga aturan yang berlaku sama dengan pemain
abstract final class NpcStrategy {
  static const int _priceStep = GameConfig.managementPriceStep;

  // Aksi sesi persiapan NPC 
  // putaran 1 belum punya riwayat sebagai dasar keputusan
  static void prepare(GameState game) {
    if (game.round == 1) return;
    for (final npc in game.rivals.where((k) => k.isActive)) {
      if (npc.type == KeeperType.altos) {
        _altos(game, npc);
      } else {
        _prion(game, npc);
      }
    }
  }

  // Riwayat pemanfaatan kapasitas dicatat sebelum kontrak putaran berjalan dibersihkan
  static void recordUtilization(GameState game, Map<Keeper, int> managedAtStart) {
    for (final npc in game.rivals) {
      if (!npc.isActive) continue;
      final managed = managedAtStart[npc] ?? 0;
      final usage = npc.capacity == 0 ? 0.0 : managed / npc.capacity;
      npc.lowUtilizationStreak = usage < 0.5 ? npc.lowUtilizationStreak + 1 : 0;
      npc.fullCapacityStreak = usage >= 1 && game.activeCompanyCount > managed
          ? npc.fullCapacityStreak + 1
          : 0;
      npc.highUtilizationStreak =
          usage >= 0.75 ? npc.highUtilizationStreak + 1 : 0;
    }
  }

  static void _altos(GameState game, Keeper npc) {
    final demand = game.activeCompanyCount > npc.managedSecrets;
    final quote = game.upgradeQuote(npc);

    if (npc.lowUtilizationStreak >= 2) {
      npc.managementPrice = max(0, npc.managementPrice - _priceStep).toInt();
    } else if (npc.fullCapacityStreak >= 2 && demand) {
      npc.managementPrice += _priceStep;
    }
    if (npc.highUtilizationStreak >= 2 &&
        quote != null &&
        npc.coins - quote.cost >= 150 &&
        game.upgradeBlock(npc) == null) {
      game.upgradeInfrastructure(npc);
    }
    final sale = game.illegalSaleQuote(npc);
    if (npc.coins < 150 &&
        sale != null &&
        sale.reward > GameConfig.operationalCost(npc.managedSecrets) &&
        sale.nextRisk <= 0.16 &&
        game.illegalSaleBlock(npc) == null) {
      game.sellSecretIllegally(npc);
    }
  }

  static void _prion(GameState game, Keeper npc) {
    final demand = game.activeCompanyCount > npc.managedSecrets;
    final quote = game.upgradeQuote(npc);

    if (npc.managedSecrets < 2) {
      npc.managementPrice = max(20, npc.managementPrice - _priceStep).toInt();
    } else if (npc.managedSecrets >= npc.capacity && demand) {
      npc.managementPrice += _priceStep;
    }
    if (npc.managedSecrets >= npc.capacity &&
        quote != null &&
        npc.coins - quote.cost >= 100 &&
        game.upgradeBlock(npc) == null) {
      game.upgradeInfrastructure(npc);
    }
    final sale = game.illegalSaleQuote(npc);
    if (sale != null &&
        sale.reward > GameConfig.operationalCost(npc.managedSecrets) * 2 &&
        sale.currentRisk < 0.16 &&
        game.illegalSaleBlock(npc) == null) {
      game.sellSecretIllegally(npc);
    }
  }
}