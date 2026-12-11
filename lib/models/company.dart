import 'dart:math';

import '../services/game_config.dart';

// Kategori perusahaan beserta jumlah dan rentang produksi koin per putaran
enum CompanyCategory {
  small(label: 'Kecil', count: 3, minIncome: 25, maxIncome: 30),
  medium(label: 'Sedang', count: 3, minIncome: 35, maxIncome: 42),
  large(label: 'Besar', count: 2, minIncome: 55, maxIncome: 65);

  const CompanyCategory({
    required this.label,
    required this.count,
    required this.minIncome,
    required this.maxIncome,
  });

  final String label;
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