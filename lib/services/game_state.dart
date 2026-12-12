import 'dart:math';

import '../models/company.dart';
import '../models/game_models.dart';
import '../models/keeper.dart';
import '../models/round_report.dart';
import 'game_config.dart';
import 'npc_strategy.dart';

class GameState {
  GameState._({
    required this.companies,
    required this.keepers,
    required Random random,
    this.round = 1,
    this.sessionPhase = SessionPhase.preparation,
    this.remainingTimerMilliseconds,
    this.report,
    this.playerCoinsStart = GameConfig.initialKeeperCoins,
    this.playerReputationStart = GameConfig.initialReputation,
    this.playerManagedStart = 0,
    this.pendingSelectionCount,
    this.gameStartedAt,
    this.gameEndedAt,
    this.playedMilliseconds = 0,
    this.totalCityProduction = 0,
    this.totalKeeperPayments = 0,
    this.totalPlayerCoinsEarned = 0,
    this.totalPlayerSecretsAcquired = 0,
    this.totalPlayerSecretsLeaked = 0,
    this.completedRounds = 0,
    this.endedAfterElimination = false,
    this.playerActiveRounds = 0,
    this.playerPriceSum = 0,
  }) : _random = random;

  factory GameState.initial({required String playerName, Random? random}) {
    var id = 1;
    final companies = [
      for (final category in CompanyCategory.values)
        for (var i = 0; i < category.count; i++)
          Company(id: id++, category: category),
    ];
    final state = GameState._(
      companies: companies,
      keepers: [
        Keeper(name: playerName, type: KeeperType.player),
        Keeper(name: KeeperType.altos.npcName!, type: KeeperType.altos),
        Keeper(name: KeeperType.prion.npcName!, type: KeeperType.prion),
      ],
      random: random ?? Random(),
    );
    state.rollCompanyIncomes();
    return state;
  }

  // Risiko Secret tidak terlindungi minimal ini membuka pemilihan Keeper darurat
  static const double _emergencyRiskThreshold = 0.4;

  final List<Company> companies;
  final List<Keeper> keepers;
  final Random _random;
  int round;

  // Data sesi untuk pemulihan
  // putaran pertama belum menggunakan timer.
  SessionPhase sessionPhase;
  int? remainingTimerMilliseconds;

  GameRoundReport? report;
  int playerCoinsStart;
  int playerReputationStart;
  int playerManagedStart;
  int? pendingSelectionCount;

  // Statistik kumulatif permainan
  // disimpan agar tetap akurat saat sesi dilanjutkan.
  DateTime? gameStartedAt;
  DateTime? gameEndedAt;

  // Waktu bermain aktif: hanya bertambah selama layar sesi permainan digunakan
  int playedMilliseconds;
  final Stopwatch _playClock = Stopwatch();

  int totalCityProduction;
  int totalKeeperPayments;
  int totalPlayerCoinsEarned;
  int totalPlayerSecretsAcquired;
  int totalPlayerSecretsLeaked;
  int completedRounds;
  bool endedAfterElimination;
  int playerActiveRounds;
  int playerPriceSum;

  final List<CompanyOffer> pendingPlayerOffers = [];

  // Membentuk ulang seluruh kondisi permainan dari data penyimpanan lokal
  factory GameState.fromJson(Map<String, dynamic> json) {
    final companies = (json['companies'] as List<dynamic>).map((item) {
      final d = item as Map<String, dynamic>;
      final c = Company(
        id: d['id'] as int,
        category: CompanyCategory.values.byName(d['category'] as String),
        coins: d['coins'] as int,
        isActive: d['isActive'] as bool,
      );
      c.income = d['income'] as int? ?? 0;
      c.unprotectedRounds = d['unprotectedRounds'] as int? ?? 0;
      return c;
    }).toList();
    final byId = {for (final c in companies) c.id: c};
    final keepers = (json['keepers'] as List<dynamic>).map((item) {
      final d = item as Map<String, dynamic>;
      final k =
          Keeper(
              name: d['name'] as String,
              type: KeeperType.values.byName(d['type'] as String),
              coins: d['coins'] as int,
              reputation: d['reputation'] as int,
              infrastructureLevel: d['infrastructureLevel'] as int,
              illegalActionCount: d['illegalActionCount'] as int,
              isActive: d['isActive'] as bool,
              managementPrice: d['managementPrice'] as int,
            )
            ..lastUpgradeRound = d['lastUpgradeRound'] as int?
            ..lastIllegalSaleRound = d['lastIllegalSaleRound'] as int?
            ..roundRevenue = d['roundRevenue'] as int? ?? 0
            ..roundExpenses = d['roundExpenses'] as int? ?? 0
            ..roundCompensation = d['roundCompensation'] as int? ?? 0
            ..lowUtilizationStreak = d['lowUtilizationStreak'] as int? ?? 0
            ..fullCapacityStreak = d['fullCapacityStreak'] as int? ?? 0
            ..highUtilizationStreak = d['highUtilizationStreak'] as int? ?? 0;
      for (final raw in d['contracts'] as List<dynamic>) {
        final cd = raw as Map<String, dynamic>;
        final company = byId[cd['companyId'] as int];
        if (company != null) {
          k.contracts.add(
            SecretContract(company: company, price: cd['price'] as int),
          );
        }
      }
      return k;
    }).toList();
    final phase =
        SessionPhase.values.asNameMap()[json['sessionPhase']] ??
        SessionPhase.preparation;
    final state = GameState._(
      companies: companies,
      keepers: keepers,
      random: Random(),
      round: json['round'] as int,
      sessionPhase: phase,
      remainingTimerMilliseconds: json['remainingTimerMilliseconds'] as int?,
      report: json['report'] is Map<String, dynamic>
          ? GameRoundReport.fromJson(json['report'] as Map<String, dynamic>)
          : null,
      playerCoinsStart:
          json['playerCoinsStart'] as int? ??
          (keepers.firstWhere((k) => k.type == KeeperType.player).coins),
      playerReputationStart: json['playerReputationStart'] as int? ?? 0,
      playerManagedStart: json['playerManagedStart'] as int? ?? 0,
      pendingSelectionCount: json['pendingSelectionCount'] as int?,
      gameStartedAt: DateTime.tryParse(json['gameStartedAt'] as String? ?? ''),
      gameEndedAt: DateTime.tryParse(json['gameEndedAt'] as String? ?? ''),
      playedMilliseconds: json['playedMilliseconds'] as int? ?? 0,
      totalCityProduction: json['totalCityProduction'] as int? ?? 0,
      totalKeeperPayments: json['totalKeeperPayments'] as int? ?? 0,
      totalPlayerCoinsEarned: json['totalPlayerCoinsEarned'] as int? ?? 0,
      totalPlayerSecretsAcquired:
          json['totalPlayerSecretsAcquired'] as int? ?? 0,
      totalPlayerSecretsLeaked: json['totalPlayerSecretsLeaked'] as int? ?? 0,
      completedRounds:
          json['completedRounds'] as int? ??
          (phase != SessionPhase.preparation && json['report'] != null
              ? json['round'] as int
              : max(0, (json['round'] as int) - 1)),
      endedAfterElimination: json['endedAfterElimination'] as bool? ?? false,
      playerActiveRounds: json['playerActiveRounds'] as int? ?? 0,
      playerPriceSum: json['playerPriceSum'] as int? ?? 0,
    );
    for (final raw in (json['pendingPlayerOffers'] as List<dynamic>? ?? [])) {
      final offer = raw as Map<String, dynamic>;
      final company = byId[offer['companyId'] as int];
      if (company != null && company.isActive) {
        state.pendingPlayerOffers.add(
          CompanyOffer(company: company, price: offer['price'] as int),
        );
      }
    }
    // Fase hasil tanpa laporan tidak dapat ditampilkan
    if (state.sessionPhase != SessionPhase.preparation &&
        state.report == null) {
      state.sessionPhase = SessionPhase.preparation;
    }

    // Jika dua Keeper NPC masih aktif, lanjutkan sebagai pengamat
    if (!state.player.isActive &&
        state.sessionPhase == SessionPhase.result &&
        !state.isGameOver) {
      state.sessionPhase = SessionPhase.eliminated;
    }

    return state;
  }

  // Data mencakup kondisi ekonomi, kontrak, dan progres setiap Keeper.
  Map<String, dynamic> toJson() => {
    'round': round,
    'sessionPhase': sessionPhase.name,
    'remainingTimerMilliseconds': remainingTimerMilliseconds,
    'playerCoinsStart': playerCoinsStart,
    'playerReputationStart': playerReputationStart,
    'playerManagedStart': playerManagedStart,
    'pendingSelectionCount': pendingSelectionCount,
    'gameStartedAt': gameStartedAt?.toUtc().toIso8601String(),
    'gameEndedAt': gameEndedAt?.toUtc().toIso8601String(),
    'playedMilliseconds': gameDuration.inMilliseconds,
    'totalCityProduction': totalCityProduction,
    'totalKeeperPayments': totalKeeperPayments,
    'totalPlayerCoinsEarned': totalPlayerCoinsEarned,
    'totalPlayerSecretsAcquired': totalPlayerSecretsAcquired,
    'totalPlayerSecretsLeaked': totalPlayerSecretsLeaked,
    'completedRounds': completedRounds,
    'endedAfterElimination': endedAfterElimination,
    'playerActiveRounds': playerActiveRounds,
    'playerPriceSum': playerPriceSum,
    'report': report?.toJson(),
    'pendingPlayerOffers': pendingPlayerOffers
        .map((o) => {'companyId': o.company.id, 'price': o.price})
        .toList(),
    'companies': [
      for (final c in companies)
        {
          'id': c.id,
          'category': c.category.name,
          'coins': c.coins,
          'isActive': c.isActive,
          'income': c.income,
          'unprotectedRounds': c.unprotectedRounds,
        },
    ],
    'keepers': [
      for (final k in keepers)
        {
          'name': k.name,
          'type': k.type.name,
          'coins': k.coins,
          'reputation': k.reputation,
          'infrastructureLevel': k.infrastructureLevel,
          'illegalActionCount': k.illegalActionCount,
          'isActive': k.isActive,
          'managementPrice': k.managementPrice,
          'lastUpgradeRound': k.lastUpgradeRound,
          'lastIllegalSaleRound': k.lastIllegalSaleRound,
          'roundRevenue': k.roundRevenue,
          'roundExpenses': k.roundExpenses,
          'roundCompensation': k.roundCompensation,
          'lowUtilizationStreak': k.lowUtilizationStreak,
          'fullCapacityStreak': k.fullCapacityStreak,
          'highUtilizationStreak': k.highUtilizationStreak,
          'contracts': [
            for (final contract in k.contracts)
              {'companyId': contract.company.id, 'price': contract.price},
          ],
        },
    ],
  };

  Keeper get player => keepers.firstWhere((k) => k.type == KeeperType.player);

  List<Keeper> get rivals => keepers.where((k) => k.type.isNpc).toList();

  // Kondisi Keeper NPC setelah keputusan persiapannya pada putaran berjalan
  List<Keeper> previewRivals() {
    final preview = GameState.fromJson(toJson());
    NpcStrategy.prepare(preview);
    return preview.rivals;
  }

  Iterable<Company> get activeCompanies => companies.where((c) => c.isActive);

  int get activeCompanyCount => activeCompanies.length;

  int get activeKeeperCount => keepers.where((k) => k.isActive).length;

  // Total koin seluruh perusahaan yang masih beroperasi
  int get totalCityCoins => activeCompanies.fold(0, (sum, c) => sum + c.coins);

  bool get isTimedRound => round > GameConfig.untimedRounds;

  // Durasi awal timer sesi: sisa waktu yang tersimpan atau durasi penuh bila belum ada
  Duration timerStartFor(Duration full) {
    final saved = remainingTimerMilliseconds;
    if (saved == null) return full;
    return Duration(milliseconds: saved.clamp(0, full.inMilliseconds).toInt());
  }

  bool get isGameOver =>
      endedAfterElimination ||
      completedRounds >= GameConfig.maxRounds ||
      activeCompanyCount == 0 ||
      activeKeeperCount <= 1;

  // Penyebab pemenang dipilih dengan prioritas kondisi eliminasi Keeper sebelum kondisi
  // ekonomi atau batas putaran sehingga satu Keeper terakhir tetap dinyatakan menang
  GameEndReason? get gameEndReason {
    if (!isGameOver) return null;
    if (endedAfterElimination) return GameEndReason.playerKeeperStopped;
    if (activeKeeperCount == 1) return GameEndReason.lastKeeperStanding;
    if (activeKeeperCount == 0) return GameEndReason.allKeepersEliminated;
    if (activeCompanyCount == 0) return GameEndReason.economicCollapse;
    return GameEndReason.maxRoundsReached;
  }

  // Pemain yang sudah tereliminasi mengakhiri permainan
  // Mengembalikan false bila tidak memenuhi syarat
  bool endAfterElimination() {
    if (player.isActive || isGameOver) return false;
    endedAfterElimination = true;
    remainingTimerMilliseconds = null;
    pausePlayClock();
    gameEndedAt ??= DateTime.now();
    return true;
  }

  String get gameOverMessage => switch (gameEndReason) {
    GameEndReason.lastKeeperStanding =>
      'Hanya tersisa satu Keeper yang beroperasi di Technotopia.',
    GameEndReason.allKeepersEliminated =>
      'Seluruh Keeper telah berhenti beroperasi.',
    GameEndReason.economicCollapse =>
      'Tidak ada perusahaan yang tersisa untuk menopang Technotopia.',
    GameEndReason.maxRoundsReached =>
      'Permainan telah berlangsung selama ${GameConfig.maxRounds} putaran.',
    GameEndReason.playerKeeperStopped =>
      'Anda tidak memiliki koin untuk dapat mengelola Secret selama satu putaran.',
    null => 'Permainan berakhir.',
  };

  String get gameOverTitle => switch (gameEndReason) {
    GameEndReason.lastKeeperStanding => 'Hanya Tersisa Satu Keeper',
    GameEndReason.allKeepersEliminated => 'Seluruh Keeper Tereliminasi',
    GameEndReason.economicCollapse => 'Perekonomian Kota telah Hancur',
    GameEndReason.maxRoundsReached => 'Batas Putaran Maksimal',
    GameEndReason.playerKeeperStopped => 'Keeper Anda Berhenti Beroperasi',
    null => 'Permainan Berakhir',
  };

  void startGame() {
    gameStartedAt ??= DateTime.now();
  }

  // Lama permainan tanpa waktu ketika permainan ditinggalkan
  Duration get gameDuration =>
      Duration(milliseconds: playedMilliseconds) + _playClock.elapsed;

  void resumePlayClock() {
    if (!isGameOver) _playClock.start();
  }

  void pausePlayClock() {
    playedMilliseconds += _playClock.elapsedMilliseconds;
    _playClock
      ..stop()
      ..reset();
  }

  // Keeper yang masih beroperasi selalu di atas yang tereliminasi, lalu
  // diurutkan menurut nilai pilihan dan nilai kedua sebagai penentu seri
  List<KeeperRanking> rankedKeepers({bool byReputation = true}) {
    final order = {for (var i = 0; i < keepers.length; i++) keepers[i]: i};
    final sorted = List<Keeper>.of(keepers)
      ..sort((a, b) {
        final result = _compareForRanking(a, b, byReputation);
        return result != 0 ? result : order[a]!.compareTo(order[b]!);
      });

    final ranking = <KeeperRanking>[];
    for (var i = 0; i < sorted.length; i++) {
      final tied =
          i > 0 && _compareForRanking(sorted[i], sorted[i - 1], byReputation) == 0;
      ranking.add(KeeperRanking(
        keeper: sorted[i],
        rank: tied ? ranking[i - 1].rank : i + 1,
      ));
    }
    return ranking;
  }

  static int _compareForRanking(Keeper a, Keeper b, bool byReputation) {
    if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
    final reputation = b.reputation.compareTo(a.reputation);
    final coins = b.coins.compareTo(a.coins);
    final primary = byReputation ? reputation : coins;
    return primary != 0 ? primary : (byReputation ? coins : reputation);
  }

  // Pemenang bergantung pada kondisi akhir
  // bila hanya satu Keeper aktif, Keeper itu otomatis peringkat 1
  // Pada kondisi lain, pemenang adalah peringkat 1 menurut filter yang dipakai
  // Kosong bila permainan belum berakhir atau tidak ada Keeper aktif
  List<Keeper> winners({bool byReputation = true}) {
    if (!isGameOver || activeKeeperCount == 0) return const [];
    return [
      for (final entry in rankedKeepers(byReputation: byReputation))
        if (entry.rank == 1) entry.keeper,
    ];
  }

  // Nama pemenang dipisahkan koma bila lebih dari satu
  String winnerNames({bool byReputation = true}) {
    final names = winners(byReputation: byReputation).map((k) => k.name);
    return names.isEmpty ? 'Tidak ada pemenang' : names.join(', ');
  }

  int get averageKeeperPaymentPerRound => completedRounds == 0
      ? 0
      : (totalKeeperPayments / completedRounds).round();

  // Mengacak produksi koin setiap perusahaan satu kali per putaran
  void rollCompanyIncomes() {
    for (final c in companies) {
      c.rollIncome(_random);
    }
  }

  // Peningkatan infrastruktur
  // Rincian upgrade berikutnya; null bila sudah mencapai level maksimal
  InfrastructureUpgradeQuote? upgradeQuote(Keeper keeper) {
    if (keeper.isMaxInfrastructureLevel) return null;
    final target = keeper.infrastructureLevel + 1;
    return InfrastructureUpgradeQuote(
      targetLevel: target,
      currentCapacity: keeper.capacity,
      nextCapacity: GameConfig.capacityForLevel(target),
      cost: GameConfig.upgradeCost(target),
      reputationBonus: GameConfig.upgradeReputationBonus(target),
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
      ..roundExpenses += quote.cost
      ..reputation += quote.reputationBonus
      ..infrastructureLevel = quote.targetLevel
      ..lastUpgradeRound = round;
    return true;
  }

  // Penjualan ilegal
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

  // Mengembalikan imbalan yang diterima atau null bila tidak dapat dilakukan
  // Risiko kebocoran naik permanen dan langsung berlaku pada pemeriksaan putaran ini.
  int? sellSecretIllegally(Keeper keeper) {
    if (illegalSaleBlock(keeper) != null) return null;
    final quote = illegalSaleQuote(keeper)!;
    keeper
      ..coins += quote.reward
      ..roundRevenue += quote.reward
      ..illegalActionCount += 1
      ..lastIllegalSaleRound = round;
    return quote.reward;
  }

  // Menyelesaikan satu putaran dan membentuk tawaran kontrak untuk putaran berikutnya
  void playRound() {
    if (sessionPhase != SessionPhase.preparation || isGameOver) return;

    final playerWasActive = player.isActive;
    if (playerWasActive) {
      playerActiveRounds++;
      playerPriceSum += player.managementPrice;
    }
    NpcStrategy.prepare(this);
    final playerContractsAtStart = List<SecretContract>.of(player.contracts);
    final managedAtStart = {
      for (final keeper in keepers) keeper: keeper.managedSecrets,
    };
    final beforeCoins = playerCoinsStart;
    final beforeRep = playerReputationStart;
    final beforeManaged = playerContractsAtStart.length;

    // Pendapatan perusahaan masuk terlebih dahulu, lalu kontrak dibayar.
    final cityProduction = companies.fold<int>(0, (sum, c) => sum + c.income);
    final incomeThisRound = {for (final c in companies) c.id: c.income};
    for (final company in activeCompanies) {
      company.coins += company.income;
      company.income = 0;
    }

    final protected = <int, (Keeper, SecretContract)>{};
    var keeperPaymentsThisRound = 0;
    for (final keeper in keepers.where((k) => k.isActive)) {
      for (final contract in List<SecretContract>.of(keeper.contracts)) {
        final company = contract.company;
        if (!company.isActive) continue;
        if (_canPayContract(
          company,
          contract.price,
          incomeThisRound[company.id] ?? 0,
        )) {
          company.coins -= contract.price;
          keeper.coins += contract.price;
          keeper.roundRevenue += contract.price;
          keeperPaymentsThisRound += contract.price;
          if (keeper.type == KeeperType.player) {
            totalPlayerSecretsAcquired++;
          }
          protected[company.id] = (keeper, contract);
        }
      }
    }

    // Biaya operasional tetap dibayarkan, termasuk ketika tidak ada Secret
    var playerOperationalCost = 0;
    for (final keeper in keepers.where((k) => k.isActive)) {
      final cost = GameConfig.operationalCost(keeper.contracts.length);
      final paid = min(keeper.coins, cost).toInt();
      keeper
        ..coins -= paid
        ..roundExpenses += paid;
      if (keeper.type == KeeperType.player) playerOperationalCost = paid;
      if (keeper.coins <= 0) keeper.isActive = false;
    }

    // Pemeriksaan kebocoran: setiap Secret diperiksa secara independen
    var playerLeaks = 0;
    for (final company in List<Company>.of(activeCompanies)) {
      final protection = protected[company.id];
      if (protection != null) {
        final keeper = protection.$1;
        final contract = protection.$2;
        if (_random.nextDouble() < keeper.leakRisk) {
          _applyLeak(keeper, contract);
          if (keeper.type == KeeperType.player) playerLeaks++;
        } else {
          company.unprotectedRounds = 0;
          keeper.reputation++;
        }
      } else {
        company.unprotectedRounds++;
        final risk = _unprotectedRisk(company.unprotectedRounds);
        if (_random.nextDouble() < risk) {
          company.isActive = false;
          company.income = 0;
        }
      }
    }

    // Riwayat utilisasi NPC dicatat sebelum kontrak putaran berjalan dibersihkan
    NpcStrategy.recordUtilization(this, managedAtStart);
    for (final keeper in keepers) {
      keeper.contracts.clear();
    }

    // Income dan kontrak berikutnya hanya dibentuk jika permainan berlanjut
    if (round < GameConfig.maxRounds &&
        activeCompanyCount > 0 &&
        activeKeeperCount > 1) {
      rollCompanyIncomes();
      _createNextRoundOffers();
    } else {
      pendingPlayerOffers.clear();
    }

    // Akumulasi statistik dilakukan satu kali setelah seluruh transaksi putaran selesai
    totalCityProduction += cityProduction;
    totalKeeperPayments += keeperPaymentsThisRound;
    totalPlayerCoinsEarned += player.roundRevenue;
    totalPlayerSecretsLeaked += playerLeaks;
    completedRounds++;

    report = GameRoundReport(
      round: round,
      playerCoinsStart: beforeCoins,
      playerReputationStart: beforeRep,
      playerManagedStart: beforeManaged,
      playerRevenue: player.roundRevenue,
      playerExpenses: player.roundExpenses,
      playerOperationalCost: playerOperationalCost,
      playerCompensation: player.roundCompensation,
      leakedSecrets: playerLeaks,
      cityProduction: cityProduction,
      activeCompanies: activeCompanyCount,
      activeKeepers: activeKeeperCount,
      playerCompanyIdsAtStart: playerContractsAtStart
          .map((c) => c.company.id)
          .toList(),
    );
    remainingTimerMilliseconds = null;

    if (!player.isActive && !isGameOver) {
      // Pemain yang tereliminasi tidak perlu melewati sesi pemilihan tawaran
      // Kontrak putaran berikutnya telah dialokasikan langsung kepada Keeper NPC
      if (playerWasActive) {
        sessionPhase = SessionPhase.eliminated;
      } else {
        _advanceObserverRound();
      }
    } else {
      sessionPhase = SessionPhase.result;
    }

    if (isGameOver) {
      pausePlayClock();
      gameEndedAt ??= DateTime.now();
    }
  }

  // Melanjutkan permainan sebagai pengamat dari hasil putaran khusus
  void continueAsObserver() {
    if (sessionPhase != SessionPhase.eliminated || isGameOver) return;
    _advanceObserverRound();
  }

  // Memajukan permainan pengamat setelah satu putaran selesai
  // Tidak ada pemilihan tawaran oleh pemain karena Keeper pemain sudah tidak aktif
  void _advanceObserverRound() {
    round++;
    for (final keeper in keepers) {
      keeper
        ..roundRevenue = 0
        ..roundExpenses = 0
        ..roundCompensation = 0;
    }
    playerCoinsStart = player.coins;
    playerReputationStart = player.reputation;
    playerManagedStart = 0;
    pendingPlayerOffers.clear();
    pendingSelectionCount = null;
    report = null;
    remainingTimerMilliseconds = null;
    sessionPhase = SessionPhase.preparation;
  }

  // Pembayaran normal: harga <= income dan <= saldo
  // Kondisi darurat: harga <= saldo bila risiko tidak terlindungi sudah mencapai batas.
  bool _canPayContract(Company company, int price, int income) {
    if (price > company.coins) return false;
    if (price <= income) return true;
    return _unprotectedRisk(company.unprotectedRounds) >=
        _emergencyRiskThreshold;
  }

  double _unprotectedRisk(int rounds) {
    if (rounds <= 0) return 0;
    var risk = 0.1;
    for (var i = 1; i < rounds; i++) {
      risk *= 2;
    }
    return min(risk, 1.0).toDouble();
  }

  void _applyLeak(Keeper keeper, SecretContract contract) {
    final company = contract.company;
    company
      ..isActive = false
      ..income = 0;
    keeper.contracts.remove(contract);
    final compensation = GameConfig.leakCompensation(
      price: contract.price,
      round: round,
    );
    final loss = GameConfig.leakReputationLoss(
      price: contract.price,
      round: round,
    );

    // Saldo yang kurang tidak menjadi utang, tetapi Keeper berhenti beroperasi
    final bankrupt = keeper.coins < compensation;
    final paid = min(keeper.coins, compensation).toInt();
    keeper
      ..coins -= paid
      ..roundCompensation += paid
      ..reputation -= loss;
    if (bankrupt || keeper.coins <= 0) keeper.isActive = false;
  }

  void _createNextRoundOffers() {
    pendingPlayerOffers.clear();
    final candidates = activeCompanies.toList();
    candidates.sort((a, b) => a.id.compareTo(b.id));
    for (final company in candidates) {
      final keeper = _chooseKeeper(company);
      if (keeper == null) continue;
      if (keeper.type == KeeperType.player) {
        pendingPlayerOffers.add(
          CompanyOffer(company: company, price: player.managementPrice),
        );
      } else {
        keeper.contracts.add(
          SecretContract(company: company, price: keeper.managementPrice),
        );
      }
    }
    // Jika pemain hanya menerima sebagian tawaran
    // prioritaskan perusahaan yang memiliki pendapatan dan saldo setelah pendapatan paling besar
    pendingPlayerOffers.sort((a, b) {
      final incomeOrder = b.company.income.compareTo(a.company.income);
      if (incomeOrder != 0) return incomeOrder;
      final balanceOrder = b.company.balanceAfterIncome.compareTo(
        a.company.balanceAfterIncome,
      );
      if (balanceOrder != 0) return balanceOrder;
      return a.company.id.compareTo(b.company.id);
    });
  }

  Keeper? _chooseKeeper(Company company, {bool excludePlayer = false}) {
    final available = keepers.where(
      (k) =>
          k.isActive &&
          (k.type == KeeperType.player
              ? k.managedSecrets + pendingPlayerOffers.length < k.capacity
              : k.managedSecrets < k.capacity) &&
          (!excludePlayer || k.type != KeeperType.player),
    );
    final normal = available
        .where(
          (k) =>
              k.managementPrice <= company.income &&
              k.managementPrice <= company.balanceAfterIncome,
        )
        .toList();
    if (normal.isNotEmpty) return _bestKeeper(normal);

    final emergencyAllowed =
        _unprotectedRisk(company.unprotectedRounds) >= _emergencyRiskThreshold;
    if (!emergencyAllowed) return null;
    final emergency = available
        .where((k) => k.managementPrice <= company.balanceAfterIncome)
        .toList();
    if (emergency.isEmpty) return null;
    emergency.sort((a, b) => a.managementPrice.compareTo(b.managementPrice));
    final cheapest = emergency.first.managementPrice;
    final tied = emergency.where((k) => k.managementPrice == cheapest).toList();
    return tied[_random.nextInt(tied.length)];
  }

  Keeper _bestKeeper(List<Keeper> candidates) {
    candidates.sort((a, b) {
      final attractivenessA = a.reputation - a.managementPrice / 5;
      final attractivenessB = b.reputation - b.managementPrice / 5;
      final attraction = attractivenessB.compareTo(attractivenessA);
      if (attraction != 0) return attraction;
      return a.managementPrice.compareTo(b.managementPrice);
    });
    final first = candidates.first;
    final top = candidates
        .where(
          (k) =>
              (k.reputation - k.managementPrice / 5) ==
                  (first.reputation - first.managementPrice / 5) &&
              k.managementPrice == first.managementPrice,
        )
        .toList();
    return top.length == 1 ? top.first : top[_random.nextInt(top.length)];
  }

  // Jumlah tawaran maksimal yang dapat diterima: tidak melebihi jumlah tawaran dan sisa kapasitas
  int get maxAcceptableOffers => min(
    pendingPlayerOffers.length,
    max(0, player.capacity - player.managedSecrets),
  ).toInt();

  int withdrawnCountFor(int acceptedCount) {
    if (report == null) return 0;
    final oldIds = report!.playerCompanyIdsAtStart.toSet();
    final selectedIds = pendingPlayerOffers
        .take(acceptedCount)
        .map((o) => o.company.id)
        .toSet();
    final leakedIds = companies
        .where((c) => !c.isActive)
        .map((c) => c.id)
        .toSet();
    final retained = oldIds.intersection(selectedIds).length;
    final leakedFromOld = oldIds.intersection(leakedIds).length;
    return max(
      0,
      report!.playerManagedStart - retained - leakedFromOld,
    ).toInt();
  }

  void completeResultSelection(int acceptedCount) {
    if (sessionPhase != SessionPhase.result) return;
    final count = acceptedCount.clamp(0, maxAcceptableOffers).toInt();
    for (final offer in pendingPlayerOffers.take(count)) {
      if (player.isActive &&
          player.managedSecrets < player.capacity &&
          offer.company.isActive) {
        player.contracts.add(
          SecretContract(company: offer.company, price: offer.price),
        );
      }
    }
    // Tawaran yang ditolak dialihkan ke Keeper lain bila kapasitas dan harga memungkinkan
    for (final offer in pendingPlayerOffers.skip(count)) {
      if (!offer.company.isActive) continue;
      final alternative = _chooseKeeper(offer.company, excludePlayer: true);
      if (alternative != null) {
        alternative.contracts.add(
          SecretContract(
            company: offer.company,
            price: alternative.managementPrice,
          ),
        );
      }
    }
    pendingPlayerOffers.clear();
    round++;
    for (final keeper in keepers) {
      keeper
        ..roundRevenue = 0
        ..roundExpenses = 0
        ..roundCompensation = 0;
    }
    playerCoinsStart = player.coins;
    playerReputationStart = player.reputation;
    playerManagedStart = player.managedSecrets;
    report = null;
    pendingSelectionCount = null;
    sessionPhase = SessionPhase.preparation;
    remainingTimerMilliseconds = null;
  }
}