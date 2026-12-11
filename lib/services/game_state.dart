import 'dart:math';

import 'game_config.dart';
import '../models/company.dart';
import '../models/keeper.dart';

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

// Kondisi permainan yang dibagikan antarlayar dan siap diganti sumber datanya
class GameState {
  GameState._({
    required this.companies,
    required this.keepers,
    required Random random,
    this.round = 1,
  }) : _random = random;

  factory GameState.initial({required String playerName, Random? random}) {
    var nextId = 1;
    final companies = [
      for (final category in CompanyCategory.values)
        for (var i = 0; i < category.count; i++)
          Company(id: nextId++, category: category),
    ];

    final state = GameState._(
      companies: companies,
      keepers: [
        Keeper(name: playerName, type: KeeperType.player),
        Keeper(name: 'Altos', type: KeeperType.altos),
        Keeper(name: 'Prion', type: KeeperType.prion),
      ],
      random: random ?? Random(),
    );
    state.rollCompanyIncomes();
    return state;
  }

  final List<Company> companies;
  final List<Keeper> keepers;
  final Random _random;
  int round;

  Keeper get player => keepers.firstWhere((k) => k.type == KeeperType.player);

  List<Keeper> get rivals => keepers.where((k) => k.type.isNpc).toList();

  Iterable<Company> get activeCompanies => companies.where((c) => c.isActive);

  int get activeCompanyCount => activeCompanies.length;

  int get activeKeeperCount => keepers.where((k) => k.isActive).length;

  // Total koin seluruh perusahaan yang masih beroperasi
  int get totalCityCoins =>
      activeCompanies.fold(0, (total, company) => total + company.coins);

  bool get isTimedRound => round > GameConfig.untimedRounds;

  // Mengacak produksi koin setiap perusahaan satu kali per putaran
  void rollCompanyIncomes() {
    for (final company in companies) {
      company.rollIncome(_random);
    }
  }

  // Peningkatan infrastruktur
  // Rincian upgrade berikutnya; null bila sudah mencapai level maksimal
  InfrastructureUpgradeQuote? upgradeQuote(Keeper keeper) {
    if (keeper.isMaxInfrastructureLevel) return null;
    final targetLevel = keeper.infrastructureLevel + 1;
    return InfrastructureUpgradeQuote(
      targetLevel: targetLevel,
      currentCapacity: keeper.capacity,
      nextCapacity: GameConfig.capacityForLevel(targetLevel),
      cost: GameConfig.upgradeCost(targetLevel),
      reputationBonus: GameConfig.upgradeReputationBonus(targetLevel),
    );
  }

  ActionBlock? upgradeBlock(Keeper keeper) {
    if (!keeper.isActive) return ActionBlock.keeperInactive;
    final quote = upgradeQuote(keeper);
    if (quote == null) return ActionBlock.maxInfrastructureLevel;
    if (keeper.lastUpgradeRound == round) return ActionBlock.upgradedThisRound;
    if (keeper.coins < quote.cost) return ActionBlock.insufficientCoins;
    return null;
  }

  // Kapasitas dan Reputation langsung bertambah setelah pembayaran
  bool upgradeInfrastructure(Keeper keeper) {
    if (upgradeBlock(keeper) != null) return false;
    final quote = upgradeQuote(keeper)!;

    keeper
      ..coins -= quote.cost
      ..reputation += quote.reputationBonus
      ..infrastructureLevel = quote.targetLevel
      ..lastUpgradeRound = round;
    return true;
  }

  // Penjualan ilegal
  // Secret yang dijual adalah Secret dengan imbalan terbesar.
  // C menggunakan saldo perusahaan setelah pendapatan, sebelum pembayaran kontrak.
  IllegalSaleQuote? illegalSaleQuote(Keeper keeper) {
    IllegalSaleQuote? best;
    for (final contract in keeper.contracts) {
      final reward = GameConfig.illegalSaleReward(
        price: contract.price,
        companyBalance: contract.company.balanceAfterIncome,
      );
      if (best == null || reward > best.reward) {
        best = IllegalSaleQuote(
          contract: contract,
          reward: reward,
          currentRisk: keeper.leakRisk,
          nextRisk: GameConfig.illegalLeakRisk(keeper.illegalActionCount + 1),
        );
      }
    }
    return best;
  }

  ActionBlock? illegalSaleBlock(Keeper keeper) {
    if (!keeper.isActive) return ActionBlock.keeperInactive;
    if (keeper.contracts.isEmpty) return ActionBlock.noManagedSecret;
    if (keeper.lastIllegalSaleRound == round) return ActionBlock.soldThisRound;
    return null;
  }

  // Mengembalikan imbalan yang diterima, atau null bila tidak dapat dilakukan
  int? sellSecretIllegally(Keeper keeper) {
    if (illegalSaleBlock(keeper) != null) return null;
    final quote = illegalSaleQuote(keeper)!;

    keeper
      ..coins += quote.reward
      ..illegalActionCount += 1
      ..lastIllegalSaleRound = round;
    return quote.reward;
  }

  // Pemeriksaan kebocoran akibat tindakan ilegal (akhir putaran)
  // Setiap Secret pada Keeper berisiko diperiksa secara independen.
  // Keeper tanpa tindakan ilegal memiliki risiko 0% sehingga tidak diundi.
  // Risiko Secret tidak terlindungi merupakan mekanisme terpisah.
  List<SecretLeak> resolveIllegalLeaks() {
    final leaks = <SecretLeak>[];

    for (final keeper in keepers) {
      final risk = keeper.leakRisk;
      if (!keeper.isActive || risk <= 0) continue;

      for (final contract in List.of(keeper.contracts)) {
        if (_random.nextDouble() >= risk) continue;
        leaks.add(_applyLeak(keeper, contract));
      }
    }
    return leaks;
  }

  SecretLeak _applyLeak(Keeper keeper, SecretContract contract) {
    final company = contract.company
      ..isActive = false
      ..income = 0;
    keeper.contracts.remove(contract);

    final compensation =
        GameConfig.leakCompensation(price: contract.price, round: round);
    final reputationLoss =
        GameConfig.leakReputationLoss(price: contract.price, round: round);

    // Saldo yang kurang tidak menjadi utang; Keeper berhenti beroperasi
    final bankrupt = keeper.coins < compensation;
    final paid = bankrupt ? keeper.coins : compensation;
    keeper
      ..coins -= paid
      ..reputation -= reputationLoss;
    if (bankrupt) keeper.isActive = false;

    return SecretLeak(
      keeper: keeper,
      company: company,
      compensationPaid: paid,
      reputationLoss: reputationLoss,
      keeperBankrupt: bankrupt,
    );
  }
}