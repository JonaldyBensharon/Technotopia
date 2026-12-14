import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/game_record.dart';
import '../models/keeper_account.dart';
import '../services/game_audio.dart';
import '../services/game_history_store.dart';
import '../services/game_statistics.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_header.dart';
import '../widgets/info_panel.dart';

typedef _StatisticsData = ({GameStatistics all, GameStatistics mine});

// Statistik seluruh permainan yang telah selesai
// Filter pertama menampilkan seluruh pemain, filter kedua hanya permainan Keeper yang sedang masuk
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.account});

  final KeeperAccount account;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late final Future<_StatisticsData?> _dataFuture;
  bool _showAllPlayers = true;

  @override
  void initState() {
    super.initState();
    _dataFuture = _load();
  }

  // null bila data gagal dimuat
  Future<_StatisticsData?> _load() async {
    try {
      // Ambil koleksi riwayat satu kali. Filter akun dilakukan pada data
      // GameRecord yang sama agar tidak menambah pembacaan Firestore kedua.
      final records = await GameHistoryStore.loadAll();
      final ownRecords = records
          .where((record) => record.belongsTo(widget.account.id))
          .toList(growable: false);

      return (
        all: GameStatistics.fromRecords(records),
        mine: GameStatistics.fromRecords(ownRecords),
      );
    } catch (error, stackTrace) {
      debugPrint('Gagal memuat riwayat permainan: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.min(
                r.maxContentWidth + r.dp(32),
                r.screenSize.width,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(r.dp(16), r.dp(8), r.dp(16), 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GameHeader(
                    onBack: () => Navigator.of(context).pop(),
                    backTooltip: 'Kembali',
                    title: 'Statistik',
                  ),
                  SizedBox(height: r.dp(8)),
                  _FilterToggle(
                    leftLabel: 'Seluruh Pemain',
                    rightLabel: widget.account.name,
                    leftSelected: _showAllPlayers,
                    onChanged: (left) => setState(() => _showAllPlayers = left),
                  ),
                  SizedBox(height: r.dp(14)),
                  Expanded(
                    child: FutureBuilder<_StatisticsData?>(
                      future: _dataFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          );
                        }
                        final data = snapshot.data;
                        if (data == null) {
                          return Center(
                            child: Text(
                              'Statistik tidak dapat dimuat.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: r.sp(14),
                              ),
                            ),
                          );
                        }
                        return SingleChildScrollView(
                          child: _buildContent(
                            r,
                            _showAllPlayers ? data.all : data.mine,
                          ),
                        );
                      },
                    ),
                  ),
                  GameActionBar(
                    buttons: [
                      GameButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Kembali'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Responsive r, GameStatistics stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameInfoPanel(
          title: 'Proporsi Kondisi Akhir Permainan',
          children: [
            GameInfoRow(
              label: 'Jumlah permainan',
              value: AppFormatters.number(stats.totalGames),
            ),
            _proportionRow(stats, GameEndCategory.maxRoundsReached,
                'Putaran maksimal'),
            _proportionRow(stats, GameEndCategory.oneKeeperLeft,
                'Hanya ada satu Keeper'),
            _proportionRow(stats, GameEndCategory.noCompanyLeft,
                'Tidak ada perusahaan tersisa'),
            _proportionRow(
                stats, GameEndCategory.other, 'Kondisi akhir lainnya'),
          ],
        ),
        if (stats.isEmpty) ...[
          SizedBox(height: r.dp(16)),
          Text(
            'Belum ada permainan yang diselesaikan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: r.sp(14),
            ),
          ),
        ] else ...[
          SizedBox(height: r.dp(14)),
          _buildCityPanel(stats.city),
          SizedBox(height: r.dp(14)),
          _buildPlayerPanel(stats.player),
        ],
      ],
    );
  }

  Widget _proportionRow(
    GameStatistics stats,
    GameEndCategory category,
    String label,
  ) {
    return GameInfoRow(label: label, value: '${stats.percentOf(category)}%');
  }

  Widget _buildCityPanel(CityStatistics city) {
    return GameInfoPanel(
      title: 'Data Kota',
      trailing: 'Rata-rata',
      children: [
        GameInfoRow(
          label: 'Total koin akhir',
          value: AppFormatters.number(city.finalCoins),
        ),
        GameInfoRow(
          label: 'Total koin terkumpul',
          value: AppFormatters.number(city.totalCoinsCollected),
        ),
        GameInfoRow(
          label: 'Total pembayaran Keeper',
          value: AppFormatters.number(city.totalKeeperPayments),
        ),
        GameInfoRow(
          label: 'Rata-rata pembayaran',
          value: '${AppFormatters.number(city.averageKeeperPayment)}/putaran',
        ),
        GameInfoRow(
          label: 'Jumlah perusahaan',
          value: AppFormatters.number(city.activeCompanies),
        ),
        GameInfoRow(
          label: 'Jumlah Keeper',
          value: AppFormatters.number(city.activeKeepers),
        ),
      ],
    );
  }

  Widget _buildPlayerPanel(PlayerStatistics player) {
    return GameInfoPanel(
      title: _showAllPlayers ? 'Data Seluruh Pemain' : 'Data Pemain',
      trailing: 'Nilai tengah',
      children: [
        GameInfoRow(
          label: 'Total koin akhir',
          value: AppFormatters.number(player.finalCoins),
        ),
        GameInfoRow(
          label: 'Jumlah koin diperoleh',
          value: '${AppFormatters.number(player.coinsPerRound)}/putaran',
        ),
        GameInfoRow(
          label: 'Harga pengelolaan secret',
          value: '${AppFormatters.number(player.managementPrice)}/putaran',
        ),
        GameInfoRow(
          label: 'Total secret diperoleh',
          value: AppFormatters.number(player.secretsAcquired),
        ),
        GameInfoRow(
          label: 'Reputasi akhir',
          value: AppFormatters.number(player.finalReputation),
        ),
        GameInfoRow(
          label: 'Kebocoran secret',
          value: AppFormatters.number(player.secretsLeaked),
        ),
        GameInfoRow(
          label: 'Durasi permainan',
          value: AppFormatters.clockHours(
            Duration(seconds: player.durationSeconds),
          ),
        ),
      ],
    );
  }
}

// Sakelar dua pilihan dengan penanda yang bergeser ke pilihan terpilih
class _FilterToggle extends StatelessWidget {
  const _FilterToggle({
    required this.leftLabel,
    required this.rightLabel,
    required this.leftSelected,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final bool leftSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    const duration = Duration(milliseconds: 200);

    return Container(
      height: r.dp(48),
      padding: EdgeInsets.all(r.dp(3)),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(r.dp(24)),
        border: Border.all(color: AppColors.outline),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedAlign(
            duration: duration,
            curve: Curves.easeOut,
            alignment:
                leftSelected ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(r.dp(21)),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(child: _segment(r, leftLabel, true, duration)),
              Expanded(child: _segment(r, rightLabel, false, duration)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _segment(Responsive r, String label, bool isLeft, Duration duration) {
    final selected = leftSelected == isLeft;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (selected) return;
          GameAudio.instance.play(GameSfx.click);
          onChanged(isLeft);
        },
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: r.dp(8)),
            child: AnimatedDefaultTextStyle(
              duration: duration,
              style: TextStyle(
                color: selected ? AppColors.onPrimary : AppColors.primary,
                fontSize: r.sp(15),
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}