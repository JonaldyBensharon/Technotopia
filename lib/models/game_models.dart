import 'company.dart';
import 'keeper.dart';

// Alasan suatu aksi sesi persiapan tidak dapat dilakukan
enum ActionBlock {
  keeperInactive,
  maxInfrastructureLevel,
  upgradedThisRound,
  insufficientCoins,
  noManagedSecret,
  soldThisRound,
}

// Fase sesi satu putaran yang disimpan bersama progres permainan
enum SessionPhase {
  preparation,
  result,

  // Hasil putaran khusus ketika Keeper pemain berhenti beroperasi
  eliminated,
}

// Rincian peningkatan infrastruktur ke level berikutnya
class InfrastructureUpgradeQuote {
  const InfrastructureUpgradeQuote({
    required this.targetLevel,
    required this.currentCapacity,
    required this.nextCapacity,
    required this.cost,
    required this.reputationBonus,
  });

  final int targetLevel;
  final int currentCapacity;
  final int nextCapacity;
  final int cost;
  final int reputationBonus;
}

// Rincian penjualan ilegal satu Secret
class IllegalSaleQuote {
  const IllegalSaleQuote({
    required this.contract,
    required this.reward,
    required this.currentRisk,
    required this.nextRisk,
  });

  final SecretContract contract;
  final int reward;
  final double currentRisk;
  final double nextRisk;
}

// Tawaran kontrak dari perusahaan kepada pemain untuk putaran berikutnya
class CompanyOffer {
  const CompanyOffer({required this.company, required this.price});
  final Company company;
  final int price;
}

// Penyebab utama permainan memasuki kondisi akhir.
enum GameEndReason {
  lastKeeperStanding,
  allKeepersEliminated,
  economicCollapse,
  maxRoundsReached,
  playerKeeperStopped,
}

// Keeper beserta nomor peringkatnya
// Keeper yang seri berbagi nomor yang sama
class KeeperRanking {
  const KeeperRanking({required this.keeper, required this.rank});

  final Keeper keeper;
  final int rank;
}
