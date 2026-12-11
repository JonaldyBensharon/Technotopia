import 'dart:math';

import 'game_config.dart';
import '../models/company.dart';
import '../models/keeper.dart';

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
}