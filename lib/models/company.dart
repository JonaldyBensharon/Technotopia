import 'dart:math';

import '../services/game_config.dart';

// Kategori perusahaan beserta jumlah dan rentang produksi koin per putaran
enum CompanyCategory {
  small(count: 3, minIncome: 28, maxIncome: 35),
  medium(count: 3, minIncome: 40, maxIncome: 50),
  large(count: 2, minIncome: 55, maxIncome: 70);

  const CompanyCategory({
    required this.count,
    required this.minIncome,
    required this.maxIncome,
  });

  final int count;
  final int minIncome;
  final int maxIncome;

  // Rentang bersifat inklusif
  int rollIncome(Random random) =>
      minIncome + random.nextInt(maxIncome - minIncome + 1);
}

class Company {
  Company({
    required this.id,
    required this.category,
    this.coins = GameConfig.initialCompanyCoins,
    this.isActive = true,
  });

  final int id;
  final CompanyCategory category;
  int coins;
  bool isActive;

  // Jumlah putaran berturut-turut tanpa Keeper yang melindungi Secret.
  int unprotectedRounds = 0;

  // Produksi koin putaran berjalan; disimpan agar tidak berubah saat UI rebuild
  int income = 0;

  // Saldo setelah memperoleh pendapatan putaran berjalan, sebelum pembayaran kontrak
  int get balanceAfterIncome => coins + income;

  void rollIncome(Random random) {
    income = isActive ? category.rollIncome(random) : 0;
  }
}