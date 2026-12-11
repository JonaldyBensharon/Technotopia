// Ringkasan transaksi yang ditampilkan pada layar hasil putaran
class GameRoundReport {
  GameRoundReport({
    required this.round,
    required this.playerCoinsStart,
    required this.playerReputationStart,
    required this.playerManagedStart,
    required this.playerRevenue,
    required this.playerExpenses,
    required this.playerOperationalCost,
    required this.playerCompensation,
    required this.leakedSecrets,
    required this.cityProduction,
    required this.activeCompanies,
    required this.activeKeepers,
    required this.playerCompanyIdsAtStart,
  });

  final int round;
  final int playerCoinsStart;
  final int playerReputationStart;
  final int playerManagedStart;
  final int playerRevenue;

  // Seluruh pengeluaran putaran (termasuk upgrade infrastruktur)
  final int playerExpenses;

  // Hanya biaya operasional pengelolaan Secret: 30 + (15 x S)
  final int playerOperationalCost;
  final int playerCompensation;
  final int leakedSecrets;
  final int cityProduction;
  final int activeCompanies;
  final int activeKeepers;
  final List<int> playerCompanyIdsAtStart;

  Map<String, dynamic> toJson() => {
        'round': round,
        'playerCoinsStart': playerCoinsStart,
        'playerReputationStart': playerReputationStart,
        'playerManagedStart': playerManagedStart,
        'playerRevenue': playerRevenue,
        'playerExpenses': playerExpenses,
        'playerOperationalCost': playerOperationalCost,
        'playerCompensation': playerCompensation,
        'leakedSecrets': leakedSecrets,
        'cityProduction': cityProduction,
        'activeCompanies': activeCompanies,
        'activeKeepers': activeKeepers,
        'playerCompanyIdsAtStart': playerCompanyIdsAtStart,
      };

  factory GameRoundReport.fromJson(Map<String, dynamic> json) =>
      GameRoundReport(
        round: json['round'] as int,
        playerCoinsStart: json['playerCoinsStart'] as int,
        playerReputationStart: json['playerReputationStart'] as int,
        playerManagedStart: json['playerManagedStart'] as int,
        playerRevenue: json['playerRevenue'] as int,
        playerExpenses: json['playerExpenses'] as int,
        playerOperationalCost: json['playerOperationalCost'] as int? ??
            json['playerExpenses'] as int,
        playerCompensation: json['playerCompensation'] as int,
        leakedSecrets: json['leakedSecrets'] as int,
        cityProduction: json['cityProduction'] as int,
        activeCompanies: json['activeCompanies'] as int,
        activeKeepers: json['activeKeepers'] as int,
        playerCompanyIdsAtStart:
            (json['playerCompanyIdsAtStart'] as List<dynamic>? ?? [])
                .cast<int>(),
      );
}