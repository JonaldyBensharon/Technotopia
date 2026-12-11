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
  static const Duration preparationDuration = Duration(seconds: 15);
  static const Duration resultDuration = Duration(seconds: 15);

  // Biaya operasional: O = 30 + (15 x S)
  static const int baseOperationalCost = 30;
  static const int operationalCostPerSecret = 15;

  static int operationalCost(int managedSecrets) =>
      baseOperationalCost + operationalCostPerSecret * managedSecrets;

  // Kapasitas Secret berdasarkan level infrastruktur (indeks 0 = level 1)
  static const List<int> _capacityByLevel = [3, 4, 5, 6, 7, 8];

  static int capacityForLevel(int level) =>
      _capacityByLevel[(level - 1).clamp(0, _capacityByLevel.length - 1)];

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
      illegalActionCount.clamp(0, _illegalLeakRisk.length - 1)];
}
