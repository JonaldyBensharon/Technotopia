import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../routes/game_routes.dart';
import '../services/app_settings.dart';
import '../services/game_audio.dart';
import '../services/game_history_store.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/info_panel.dart';
import '../widgets/keeper_leaderboard.dart';
import '../widgets/session_frame.dart';

/// Layar akhir yang hanya ditampilkan ketika GameState menyatakan permainan berakhir.
class GameOverScreen extends StatefulWidget {
  const GameOverScreen({super.key, required this.session});

  final GameSession session;

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen> {
  bool _isLeaving = false;

  // Filter pemeringkatan menentukan urutan dan pemenang bila tidak ada pemenang langsung
  bool _sortByReputation = true;

  // Penanda rekor baru ditampilkan setelah skor berhasil disimpan
  bool _isNewRecord = false;

  GameSession get _session => widget.session;

  GameState get _game => _session.game;

  @override
  void initState() {
    super.initState();
    _session.exitRequested.addListener(_onExitRequested);
    _recordHistory();
    // Dialog keluar dari layar sesi sebelumnya bisa sudah dikonfirmasi
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onExitRequested();
      _submitHighScore();
    });
  }

  // Menyimpan reputasi akhir sebagai skor tertinggi bila memecahkan rekor
  Future<void> _submitHighScore() async {
    final score = _game.player.reputation;
    final isRecord = await AppSettings.instance.submitScore(score);
    if (!mounted) return;
    setState(() => _isNewRecord = isRecord);
    await GameAudio.instance.play(
      isRecord ? GameSfx.success : GameSfx.gameover,
    );
  }

  Future<void> _recordHistory() async {
    try {
      await GameHistoryStore.record(_game);
    } catch (error) {
      debugPrint('Riwayat permainan gagal dicatat: $error');
    }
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
    await GameRoutes.returnToNewGameOverview(context, _session);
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
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(r),
                            SizedBox(height: r.dp(10)),
                            _buildOutcomePanel(r),
                            SizedBox(height: r.dp(12)),
                            KeeperLeaderboard(
                              game: _game,
                              sortByReputation: _sortByReputation,
                              onSortChanged: (value) =>
                                  setState(() => _sortByReputation = value),
                            ),
                            SizedBox(height: r.dp(12)),
                            _buildCityPanel(),
                            SizedBox(height: r.dp(12)),
                            _buildAchievementPanel(),
                            const Spacer(),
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
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Responsive r) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: r.dp(5)),
      child: Text(
        'Permainan Berakhir',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.primary,
          fontSize: r.sp(24),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildOutcomePanel(Responsive r) {
    return GameNoticePanel(
      title: _game.gameOverTitle,
      message: _game.gameOverMessage,
      footer: [
        if (_isNewRecord) ...[
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.dp(12),
              vertical: r.dp(8),
            ),
            decoration: BoxDecoration(
              color: AppColors.coin,
              borderRadius: BorderRadius.circular(r.dp(10)),
            ),
            child: Text(
              'Rekor Baru! Skor tertinggi: ${AppFormatters.number(_game.player.reputation)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: r.sp(14),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(height: r.dp(10)),
        ],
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