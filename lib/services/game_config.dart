// Konfigurasi aturan permainan yang digunakan bersama oleh logika dan UI
abstract final class GameConfig {
  // Kondisi awal
  static const int maxRounds = 20;
  static const int initialCompanyCoins = 500;
  static const int initialKeeperCoins = 500;
  static const int initialReputation = 0;
  static const int initialInfrastructureLevel = 1;

  // Harga pengelolaan Secret
  // Pemain bebas menentukan harga selama tidak kurang dari batas minimal
  static const int minimumManagementPrice = 0;
  static const int managementPriceStep = 5;

  // Timer sesi: putaran pertama tidak menggunakan batas waktu
  static const int untimedRounds = 1;
  static const Duration preparationDuration = Duration(seconds: 20);
  static const Duration resultDuration = Duration(seconds: 20);

  // Biaya operasional: O = 30 + (15 x S)
  static const int baseOperationalCost = 30;
  static const int operationalCostPerSecret = 15;

  static int operationalCost(int managedSecrets) =>
      baseOperationalCost + operationalCostPerSecret * managedSecrets;

  // Kapasitas Secret berdasarkan level infrastruktur (indeks 0 = level 1)
  static const List<int> _capacityByLevel = [3, 4, 5, 6, 7, 8];

  static int get maxInfrastructureLevel => _capacityByLevel.length;

  static int capacityForLevel(int level) =>
      _capacityByLevel[(level - 1).clamp(0, _capacityByLevel.length - 1).toInt()];

  // Biaya dan bonus Reputation untuk mencapai level tujuan (indeks 0 = level 2)
  static const List<int> _upgradeCostByLevel = [350, 450, 600, 800, 1000];
  static const List<int> _upgradeReputationByLevel = [2, 2, 3, 3, 5];

  static int upgradeCost(int targetLevel) =>
      _upgradeCostByLevel[_upgradeIndex(targetLevel)];

  static int upgradeReputationBonus(int targetLevel) =>
      _upgradeReputationByLevel[_upgradeIndex(targetLevel)];

  static int _upgradeIndex(int targetLevel) {
    assert(
      targetLevel >= 2 && targetLevel <= maxInfrastructureLevel,
      'Level tujuan upgrade harus 2 sampai $maxInfrastructureLevel',
    );
    return targetLevel - 2;
  }

  // Risiko kebocoran permanen berdasarkan jumlah tindakan ilegal (rasio 0–1)
  static const List<double> _illegalLeakRisk = [
    0.0,
    0.02,
    0.04,
    0.08,
    0.16,
    0.32,
    0.64,
    0.80,
  ];

  static double illegalLeakRisk(int illegalActionCount) => _illegalLeakRisk[
      illegalActionCount.clamp(0, _illegalLeakRisk.length - 1).toInt()];

  // Imbalan penjualan ilegal: B = floor(2P + 0,1C)
  static int illegalSaleReward({
    required int price,
    required int companyBalance,
  }) =>
      2 * price + companyBalance ~/ 10;

  // Kompensasi kebocoran: G = P x (5 + floor((t - 1) / 4))
  static int leakCompensation({required int price, required int round}) =>
      price * (5 + (round - 1) ~/ 4);

  // Pengurangan Reputation: L = 2 + floor(P / 25) + floor((t - 1) / 5)
  static int leakReputationLoss({required int price, required int round}) =>
      2 + price ~/ 25 + (round - 1) ~/ 5;
}