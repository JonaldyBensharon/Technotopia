import '../services/game_state.dart';
import 'game_models.dart';

// Kategori kondisi akhir yang ditampilkan pada layar Statistik
// Urutan deklarasi sama dengan urutan tampil dan menjadi penentu seri pembulatan proporsi
enum GameEndCategory {
  maxRoundsReached,
  oneKeeperLeft,
  noCompanyLeft,
  other;

  // Keeper yang tereliminasi semua dan pemain yang berhenti masuk ke kategori lainnya
  static GameEndCategory fromReason(GameEndReason reason) => switch (reason) {
        GameEndReason.maxRoundsReached => maxRoundsReached,
        GameEndReason.lastKeeperStanding => oneKeeperLeft,
        GameEndReason.economicCollapse => noCompanyLeft,
        GameEndReason.allKeepersEliminated ||
        GameEndReason.playerKeeperStopped =>
          other,
      };

  // Nama yang tidak dikenal dihitung sebagai kategori lainnya
  static GameEndCategory fromName(Object? name) =>
      GameEndCategory.values.asNameMap()[name] ?? other;
}

// Pembagian bilangan bulat dengan pembulatan ke bilangan terdekat
// (setengah dibulatkan menjauhi nol)
int divideRounded(int numerator, int denominator) {
  if (denominator == 0) return 0;
  final sign = numerator < 0 ? -1 : 1;
  return sign * ((numerator.abs() * 2 + denominator) ~/ (denominator * 2));
}

// Catatan ringkas satu permainan yang telah selesai milik satu pemain
// Hanya berisi nilai akhir (bukan state permainan) sehingga dapat disimpan lokal
// maupun dikirim ke backend dengan bentuk JSON yang sama
// Statistik dihitung dari kumpulan catatan ini oleh GameStatistics
class GameRecord {
  const GameRecord({
    required this.id,
    required this.accountId,
    required this.keeperName,
    required this.endedAt,
    required this.category,
    required this.cityFinalCoins,
    required this.cityTotalCoinsCollected,
    required this.cityTotalKeeperPayments,
    required this.cityAverageKeeperPayment,
    required this.cityActiveCompanies,
    required this.cityActiveKeepers,
    required this.playerFinalCoins,
    required this.playerCoinsPerRound,
    required this.playerManagementPrice,
    required this.playerSecretsAcquired,
    required this.playerFinalReputation,
    required this.playerSecretsLeaked,
    required this.durationSeconds,
  });

  // Mengembalikan null bila permainan belum berakhir
  static GameRecord? fromGame(GameState game, {required String accountId}) {
    final reason = game.gameEndReason;
    if (reason == null) return null;

    final player = game.player;
    final startedAt = game.gameStartedAt ?? game.gameEndedAt;

    // Putaran saat Keeper pemain masih beroperasi; progres lama tanpa data ini
    // memakai jumlah putaran yang telah selesai
    final rounds = game.playerActiveRounds > 0
        ? game.playerActiveRounds
        : game.completedRounds;

    return GameRecord(
      id: '$accountId|'
          '${startedAt?.toUtc().toIso8601String() ?? 'unknown'}',
      accountId: accountId,
      keeperName: player.name,
      endedAt: game.gameEndedAt ?? DateTime.now(),
      category: GameEndCategory.fromReason(reason),
      cityFinalCoins: game.totalCityCoins,
      cityTotalCoinsCollected: game.totalCityProduction,
      cityTotalKeeperPayments: game.totalKeeperPayments,
      cityAverageKeeperPayment: game.averageKeeperPaymentPerRound,
      cityActiveCompanies: game.activeCompanyCount,
      cityActiveKeepers: game.activeKeeperCount,
      playerFinalCoins: player.coins,
      playerCoinsPerRound: divideRounded(game.totalPlayerCoinsEarned, rounds),
      playerManagementPrice: game.playerActiveRounds > 0
          ? divideRounded(game.playerPriceSum, game.playerActiveRounds)
          : player.managementPrice,
      playerSecretsAcquired: game.totalPlayerSecretsAcquired,
      playerFinalReputation: player.reputation,
      playerSecretsLeaked: game.totalPlayerSecretsLeaked,
      durationSeconds: game.gameDuration.inSeconds,
    );
  }

  // Melempar FormatException bila data tidak sesuai
  factory GameRecord.fromJson(Map<String, dynamic> json) {
    int number(String key) {
      final value = json[key];
      if (value is num) return value.toInt();
      throw FormatException('Nilai "$key" pada catatan permainan tidak valid.');
    }

    final id = json['id'];
    final name = json['keeperName'];
    if (id is! String || name is! String) {
      throw const FormatException('Identitas catatan permainan tidak valid.');
    }

    return GameRecord(
      id: id,
      // Catatan lama tanpa accountId hanya dihitung pada statistik seluruh pemain
      accountId: json['accountId'] as String? ?? '',
      keeperName: name,
      endedAt: DateTime.parse(json['endedAt'] as String),
      category: GameEndCategory.fromName(json['category']),
      cityFinalCoins: number('cityFinalCoins'),
      cityTotalCoinsCollected: number('cityTotalCoinsCollected'),
      cityTotalKeeperPayments: number('cityTotalKeeperPayments'),
      cityAverageKeeperPayment: number('cityAverageKeeperPayment'),
      cityActiveCompanies: number('cityActiveCompanies'),
      cityActiveKeepers: number('cityActiveKeepers'),
      playerFinalCoins: number('playerFinalCoins'),
      playerCoinsPerRound: number('playerCoinsPerRound'),
      playerManagementPrice: number('playerManagementPrice'),
      playerSecretsAcquired: number('playerSecretsAcquired'),
      playerFinalReputation: number('playerFinalReputation'),
      playerSecretsLeaked: number('playerSecretsLeaked'),
      durationSeconds: number('durationSeconds'),
    );
  }

  // Identitas permainan: ID akun Keeper dan waktu mulai
  // Dipakai agar permainan yang sama tidak tercatat dua kali
  final String id;
  final String accountId;
  final String keeperName;
  final DateTime endedAt;
  final GameEndCategory category;

  // Kondisi kota saat permainan berakhir
  final int cityFinalCoins;
  final int cityTotalCoinsCollected;
  final int cityTotalKeeperPayments;
  final int cityAverageKeeperPayment;
  final int cityActiveCompanies;
  final int cityActiveKeepers;

  // Pencapaian pemain; nilai per putaran dihitung pada putaran Keeper pemain
  // masih beroperasi
  final int playerFinalCoins;
  final int playerCoinsPerRound;
  final int playerManagementPrice;
  final int playerSecretsAcquired;
  final int playerFinalReputation;
  final int playerSecretsLeaked;
  final int durationSeconds;

  bool belongsTo(String accountId) =>
      this.accountId.isNotEmpty && this.accountId == accountId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'accountId': accountId,
        'keeperName': keeperName,
        'endedAt': endedAt.toUtc().toIso8601String(),
        'category': category.name,
        'cityFinalCoins': cityFinalCoins,
        'cityTotalCoinsCollected': cityTotalCoinsCollected,
        'cityTotalKeeperPayments': cityTotalKeeperPayments,
        'cityAverageKeeperPayment': cityAverageKeeperPayment,
        'cityActiveCompanies': cityActiveCompanies,
        'cityActiveKeepers': cityActiveKeepers,
        'playerFinalCoins': playerFinalCoins,
        'playerCoinsPerRound': playerCoinsPerRound,
        'playerManagementPrice': playerManagementPrice,
        'playerSecretsAcquired': playerSecretsAcquired,
        'playerFinalReputation': playerFinalReputation,
        'playerSecretsLeaked': playerSecretsLeaked,
        'durationSeconds': durationSeconds,
      };
}