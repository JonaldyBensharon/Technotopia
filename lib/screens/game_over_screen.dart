import 'package:flutter/material.dart';

import '../routes/game_routes.dart';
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

  GameSession get _session => widget.session;

  GameState get _game => _session.game;

  @override
  void initState() {
    super.initState();
    _session.exitRequested.addListener(_onExitRequested);
    // Dialog keluar dari layar sesi sebelumnya bisa sudah dikonfirmasi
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

    final keeperName = _session.keeperName;
    try {
      await _session.discard();
    } catch (error) {
      debugPrint('Progres gagal dihapus: $error');
    }
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      GameRoutes.newGameOverview(keeperName),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _returnToOverview();
      },
      child: Scaffold(
        body: DialogShade(
          listenable: _session.dialogOpen,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                r.dp(16),
                r.dp(8),
                r.dp(16),
                r.dp(16),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: r.maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(r),
                      SizedBox(height: r.dp(12)),
                      _buildOutcomePanel(r),
                      SizedBox(height: r.dp(16)),
                      KeeperLeaderboard(game: _game),
                      SizedBox(height: r.dp(16)),
                      _buildCityPanel(),
                      SizedBox(height: r.dp(16)),
                      _buildAchievementPanel(),
                      SizedBox(height: r.dp(20)),
                      GameButton(
                        onPressed: _isLeaving ? null : _returnToOverview,
                        child: const Text('Kembali'),
                      ),
                    ],
                  ),
                ),
              ),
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
          _game.winner?.name ?? 'Tidak ada pemenang',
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