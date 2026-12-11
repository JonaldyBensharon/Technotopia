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

// Kebocoran Secret yang terjadi pada pemeriksaan akhir putaran
class SecretLeak {
  const SecretLeak({
    required this.keeper,
    required this.company,
    required this.compensationPaid,
    required this.reputationLoss,
    required this.keeperBankrupt,
  });

  final Keeper keeper;
  final Company company;
  final int compensationPaid;
  final int reputationLoss;
  final bool keeperBankrupt;
}

// Tawaran kontrak dari perusahaan kepada pemain untuk putaran berikutnya
class CompanyOffer {
  const CompanyOffer({required this.company, required this.price});
  final Company company;
  final int price;
}