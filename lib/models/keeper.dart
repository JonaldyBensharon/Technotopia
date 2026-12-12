import 'dart:math';

import 'company.dart';
import '../services/game_config.dart';

// Jenis Keeper beserta harga awal dan pendekatan strateginya
enum KeeperType {
  player(initialPrice: 30),

  // Strategic Profit Optimizer (Altos): keuntungan optimal dengan cadangan keuangan
  altos(initialPrice: 30, npcName: 'Altos'),

  // Aggressive Market Competitor (Prion): merebut pasar dan memperbesar kapasitas
  prion(initialPrice: 25, npcName: 'Prion');

  const KeeperType({required this.initialPrice, this.npcName});

  final int initialPrice;

  // null untuk Keeper pemain
  final String? npcName;

  // Nama Keeper NPC tidak boleh dipakai sebagai akun pemain
  static bool isNpcName(String name) {
    final normalized = name.trim().toLowerCase();
    return values.any((type) => type.npcName?.toLowerCase() == normalized);
  }

  bool get isNpc => this != KeeperType.player;
}

// Kontrak pengelolaan satu Secret selama satu putaran beserta harga yang disepakati
class SecretContract {
  const SecretContract({required this.company, required this.price});

  final Company company;
  final int price;
}

class Keeper {
  Keeper({
    required this.name,
    required this.type,
    this.coins = GameConfig.initialKeeperCoins,
    this.reputation = GameConfig.initialReputation,
    this.infrastructureLevel = GameConfig.initialInfrastructureLevel,
    this.illegalActionCount = 0,
    this.isActive = true,
    int? managementPrice,
  }) : _managementPrice = normalizePrice(managementPrice ?? type.initialPrice);

  final String name;
  final KeeperType type;
  int coins;
  int reputation;
  int infrastructureLevel;
  int illegalActionCount;
  bool isActive;
  int _managementPrice;

  // Secret yang sedang dikelola pada putaran berjalan
  final List<SecretContract> contracts = [];

  // Penanda batas satu upgrade dan satu penjualan ilegal setiap putaran
  int? lastUpgradeRound;
  int? lastIllegalSaleRound;

  // Statistik transaksi pada putaran berjalan, termasuk aksi sesi persiapan
  int roundRevenue = 0;
  int roundExpenses = 0;
  int roundCompensation = 0;

  // Riwayat pemanfaatan kapasitas untuk strategi NPC.
  int lowUtilizationStreak = 0;
  int fullCapacityStreak = 0;
  int highUtilizationStreak = 0;

  int get managementPrice => _managementPrice;

  set managementPrice(int value) => _managementPrice = normalizePrice(value);
  int get activePrice =>
      contracts.isEmpty ? managementPrice : contracts.first.price;

  int get managedSecrets => contracts.length;

  int get capacity => GameConfig.capacityForLevel(infrastructureLevel);

  double get capacityUsage => capacity == 0
      ? 0
      : (managedSecrets / capacity).clamp(0.0, 1.0).toDouble();

  int get operationalCost => GameConfig.operationalCost(managedSecrets);

  bool get isMaxInfrastructureLevel =>
      infrastructureLevel >= GameConfig.maxInfrastructureLevel;

  /// Risiko kebocoran akibat tindakan ilegal dalam bentuk rasio 0–1
  double get leakRisk => GameConfig.illegalLeakRisk(illegalActionCount);

  // Harga tidak boleh kurang dari batas minimal dan tidak memiliki batas maksimal
  static int normalizePrice(int value) =>
      max(GameConfig.minimumManagementPrice, value).toInt();
}