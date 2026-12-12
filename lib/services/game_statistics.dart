import '../models/game_record.dart';

// Rata-rata data kota dari seluruh permainan yang dihitung
class CityStatistics {
  const CityStatistics({
    required this.finalCoins,
    required this.totalCoinsCollected,
    required this.totalKeeperPayments,
    required this.averageKeeperPayment,
    required this.activeCompanies,
    required this.activeKeepers,
  });

  final int finalCoins;
  final int totalCoinsCollected;
  final int totalKeeperPayments;
  final int averageKeeperPayment;
  final int activeCompanies;
  final int activeKeepers;
}

// Nilai tengah (median) data pemain dari seluruh permainan yang dihitung
class PlayerStatistics {
  const PlayerStatistics({
    required this.finalCoins,
    required this.coinsPerRound,
    required this.managementPrice,
    required this.secretsAcquired,
    required this.finalReputation,
    required this.secretsLeaked,
    required this.durationSeconds,
  });

  final int finalCoins;
  final int coinsPerRound;
  final int managementPrice;
  final int secretsAcquired;
  final int finalReputation;
  final int secretsLeaked;
  final int durationSeconds;
}

// Statistik dari sekumpulan catatan permainan yang telah selesai
// Data kota memakai rata-rata, data pemain memakai median karena nilainya dapat
// sangat miring akibat kendali penuh pemain atas harga dan keputusan lainnya
// Hanya fungsi murni tanpa akses penyimpanan sehingga dapat diuji sendiri dan
// dipakai ulang bila catatan berasal dari backend
class GameStatistics {
  const GameStatistics._({
    required this.totalGames,
    required this.endPercentages,
    required this.city,
    required this.player,
  });

  factory GameStatistics.fromRecords(List<GameRecord> records) {
    final counts = <GameEndCategory, int>{};
    for (final record in records) {
      counts[record.category] = (counts[record.category] ?? 0) + 1;
    }

    return GameStatistics._(
      totalGames: records.length,
      endPercentages: _percentages(counts, records.length),
      city: CityStatistics(
        finalCoins: _mean(records.map((r) => r.cityFinalCoins)),
        totalCoinsCollected:
            _mean(records.map((r) => r.cityTotalCoinsCollected)),
        totalKeeperPayments:
            _mean(records.map((r) => r.cityTotalKeeperPayments)),
        averageKeeperPayment:
            _mean(records.map((r) => r.cityAverageKeeperPayment)),
        activeCompanies: _mean(records.map((r) => r.cityActiveCompanies)),
        activeKeepers: _mean(records.map((r) => r.cityActiveKeepers)),
      ),
      player: PlayerStatistics(
        finalCoins: _median(records.map((r) => r.playerFinalCoins)),
        coinsPerRound: _median(records.map((r) => r.playerCoinsPerRound)),
        managementPrice: _median(records.map((r) => r.playerManagementPrice)),
        secretsAcquired: _median(records.map((r) => r.playerSecretsAcquired)),
        finalReputation: _median(records.map((r) => r.playerFinalReputation)),
        secretsLeaked: _median(records.map((r) => r.playerSecretsLeaked)),
        durationSeconds: _median(records.map((r) => r.durationSeconds)),
      ),
    );
  }

  final int totalGames;

  // Persentase bulat setiap kategori; jumlahnya 100 bila ada permainan
  final Map<GameEndCategory, int> endPercentages;
  final CityStatistics city;
  final PlayerStatistics player;

  bool get isEmpty => totalGames == 0;

  int percentOf(GameEndCategory category) => endPercentages[category] ?? 0;

  // Proporsi dibulatkan ke persen bulat dengan metode sisa terbesar
  // kategori dengan bagian desimal terbesar yang dibulatkan ke atas
  // agar jumlahnya tepat 100%
  static Map<GameEndCategory, int> _percentages(
    Map<GameEndCategory, int> counts,
    int total,
  ) {
    final result = {for (final c in GameEndCategory.values) c: 0};
    if (total == 0) return result;

    final remainders = <GameEndCategory, int>{};
    var assigned = 0;
    for (final category in GameEndCategory.values) {
      final scaled = (counts[category] ?? 0) * 100;
      result[category] = scaled ~/ total;
      remainders[category] = scaled % total;
      assigned += scaled ~/ total;
    }

    final byRemainder = GameEndCategory.values.toList()
      ..sort((a, b) {
        final order = remainders[b]!.compareTo(remainders[a]!);
        return order != 0 ? order : a.index.compareTo(b.index);
      });
    for (final category in byRemainder.take(100 - assigned)) {
      result[category] = result[category]! + 1;
    }
    return result;
  }

  static int _mean(Iterable<int> values) {
    final list = values.toList();
    if (list.isEmpty) return 0;
    return divideRounded(list.fold(0, (sum, value) => sum + value), list.length);
  }

  static int _median(Iterable<int> values) {
    final list = values.toList()..sort();
    if (list.isEmpty) return 0;
    final middle = list.length ~/ 2;
    if (list.length.isOdd) return list[middle];
    return divideRounded(list[middle - 1] + list[middle], 2);
  }
}