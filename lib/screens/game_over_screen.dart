import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../routes/game_routes.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_header.dart';
import '../widgets/info_panel.dart';
import '../widgets/keeper_leaderboard.dart';
import '../widgets/session_frame.dart';

// Layar akhir yang hanya ditampilkan ketika GameState menyatakan permainan berakhir.
class GameOverScreen extends StatefulWidget {
  const GameOverScreen({super.key, required this.session});

  final GameSession session;

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen> {
  bool _isLeaving = false;
  bool _isOpeningStatistics = false;

  // Pencatatan hasil permainan ke riwayat statistik
  late final Future<void> _recording;
  bool _recordingSucceeded = false;

  // Filter pemeringkatan menentukan urutan dan pemenang bila tidak ada pemenang langsung
  bool _sortByReputation = true;

  GameSession get _session => widget.session;

  GameState get _game => _session.game;

  Future<void> _recordResultSafely() async {
    try {
      await _session.recordResult();
      _recordingSucceeded = true;
    } catch (error, stackTrace) {
      debugPrint('Hasil permainan belum tersimpan: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  void initState() {
    super.initState();
    _recording = _recordResultSafely();
    _session.exitRequested.addListener(_onExitRequested);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onExitRequested());
  }

  @override
  void dispose() {
    _session.exitRequested.removeListener(_onExitRequested);
    super.dispose();
  }

  // Dialog keluar masih terbuka ketika permainan berakhir lalu dikonfirmasi:
  // pemain kembali ke overview seperti tombol Kembali.
  void _onExitRequested() {
    if (!mounted || !_session.exitRequested.value) return;
    _session.exitRequested.value = false;
    _returnToOverview();
  }

  Future<void> _returnToOverview() async {
    if (_isLeaving) return;
    setState(() => _isLeaving = true);
    final completed =
        await GameRoutes.returnToNewGameOverview(context, _session);
    if (!completed && mounted) setState(() => _isLeaving = false);
  }

  // Hasil permainan yang selesai dicatat lebih dulu agar ikut terhitung
  Future<void> _openStatistics() async {
    if (_isOpeningStatistics || _isLeaving) return;
    _isOpeningStatistics = true;
    await _recording;
    if (!mounted) return;
    if (!_recordingSucceeded) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Statistik belum dapat dibuka karena hasil permainan belum tersimpan.',
            ),
          ),
        );
    } else if (!_isLeaving) {
      await Navigator.of(context).push(
        GameRoutes.statistics(_session.account),
      );
    }
    _isOpeningStatistics = false;
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final topPadding = r.dp(8);
    final bottomPadding = r.dp(12);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _returnToOverview();
      },
      child: Scaffold(
        body: DialogShade(
          listenable: _session.dialogOpen,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final minHeight = math.max(
                  0.0,
                  constraints.maxHeight - topPadding - bottomPadding,
                );

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    r.dp(16),
                    topPadding,
                    r.dp(16),
                    bottomPadding,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: r.maxContentWidth,
                        minHeight: minHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(),
                              SizedBox(height: r.dp(12)),
                              _buildOutcomePanel(r),
                              SizedBox(height: r.dp(15)),
                              KeeperLeaderboard(
                                game: _game,
                                sortByReputation: _sortByReputation,
                                onSortChanged: (value) => setState(
                                    () => _sortByReputation = value),
                              ),
                              SizedBox(height: r.dp(15)),
                              _buildCityPanel(),
                              SizedBox(height: r.dp(15)),
                              _buildAchievementPanel(),
                            ],
                          ),
                          GameActionBar(
                            buttons: [
                              GameButton(
                                onPressed:
                                    _isLeaving ? null : _returnToOverview,
                                child: const Text('Kembali'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return GameHeader.titleOnly(
      title: 'Permainan Berakhir',
      action: GameHeaderAction.statistics(
        onPressed: _isLeaving ? null : _openStatistics,
      ),
    );
  }

  Widget _buildOutcomePanel(Responsive r) {
    return GameNoticePanel(
      title: _game.gameOverTitle,
      message: _game.gameOverMessage,
      footer: [
        SizedBox(height: r.dp(8)),
        Text(
          'Pemenang:',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(14),
          ),
        ),
        SizedBox(height: r.dp(3)),
        Text(
          _game.winnerNames(byReputation: _sortByReputation),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: r.sp(20),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildCityPanel() {
    return GameInfoPanel(
      title: 'Data Kota',
      children: [
        GameInfoRow(
          label: 'Total koin akhir',
          value: AppFormatters.number(_game.totalCityCoins),
        ),
        GameInfoRow(
          label: 'Total koin terkumpul',
          value: AppFormatters.number(_game.totalCityProduction),
        ),
        GameInfoRow(
          label: 'Total pembayaran Keeper',
          value: AppFormatters.number(_game.totalKeeperPayments),
        ),
        GameInfoRow(
          label: 'Rata-rata pembayaran',
          value:
              '${AppFormatters.number(_game.averageKeeperPaymentPerRound)}/putaran',
        ),
        GameInfoRow(
          label: 'Jumlah Perusahaan',
          value: '${_game.activeCompanyCount}',
        ),
        GameInfoRow(
          label: 'Jumlah Keeper',
          value: '${_game.activeKeeperCount}',
        ),
      ],
    );
  }

  Widget _buildAchievementPanel() {
    return GameInfoPanel(
      title: 'Pencapaian',
      children: [
        GameInfoRow(
          label: 'Total koin diperoleh',
          value: AppFormatters.number(_game.totalPlayerCoinsEarned),
        ),
        GameInfoRow(
          label: 'Total secret diperoleh',
          value: '${_game.totalPlayerSecretsAcquired}',
        ),
        GameInfoRow(
          label: 'Kebocoran secret',
          value: '${_game.totalPlayerSecretsLeaked}',
          valueColor: _game.totalPlayerSecretsLeaked == 0
              ? AppColors.primary
              : AppColors.error,
        ),
        GameInfoRow(
          label: 'Durasi permainan',
          value: AppFormatters.clockHours(_game.gameDuration),
        ),
      ],
    );
  }
}