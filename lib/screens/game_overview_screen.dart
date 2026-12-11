import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/keeper.dart';
import '../services/game_config.dart';
import '../services/game_progress_store.dart';
import '../services/game_state.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_dialog.dart';
import '../widgets/game_header.dart';
import '../widgets/game_panel.dart';
import 'preparation_screen.dart';

// Layar informasi permainan sebelum memulai atau melanjutkan sesi permainan.
class GameOverviewScreen extends StatefulWidget {
  const GameOverviewScreen({
    super.key,
    required this.game,
    required this.isResume,
  });

  final GameState game;
  final bool isResume;

  @override
  State<GameOverviewScreen> createState() => _GameOverviewScreenState();
}

class _GameOverviewScreenState extends State<GameOverviewScreen> {
  // Batas lebar minimal untuk menampilkan dua kolom
  static const double _twoColumnMinWidth = 640;

  late GameState _game;
  late bool _isResume;
  bool _isProcessing = false;

  Keeper get _player => _game.player;

  @override
  void initState() {
    super.initState();
    _game = widget.game;
    _isResume = widget.isResume;
  }

  Future<void> _openPreparation({required bool restart}) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    if (restart) _game = GameState.initial(playerName: _player.name);
    final game = _game;
    final keeperName = _player.name;

    try {
      // Permainan dianggap dimulai sejak progres pertama disimpan
      await GameProgressStore.save(keeperName, game);
      if (!mounted) return;
      setState(() => _isResume = true);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PreparationScreen(
            game: game,
            onSave: (updatedGame) =>
                GameProgressStore.save(keeperName, updatedGame),
          ),
        ),
      );
    } catch (error) {
      debugPrint('Gagal membuka sesi persiapan: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progres permainan gagal disimpan.')),
        );
      }
    } finally {
      // Data ditampilkan kembali tepat seperti saat sesi ditinggalkan
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _restartGame() async {
    if (_isProcessing) return;
    final confirmed = await showGameDialog<bool>(
      context,
      title: 'Ulangi permainan?',
      message:
          'Seluruh progres permainan saat ini akan diganti dengan '
          'kondisi awal putaran pertama.',
      leading: const GameDialogAction(
        child: Text('Batal'),
        tone: GameButtonTone.danger,
        value: false,
      ),
      trailing: const GameDialogAction(
        child: Text('Ulangi'),
        tone: GameButtonTone.primary,
        value: true,
      ),
    );
    if (confirmed == true && mounted) {
      await _openPreparation(restart: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final horizontalPadding = r.dp(16);
    final topPadding = r.dp(8);
    final bottomPadding = r.dp(12);
    final columnGap = r.dp(20);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Layar lebar  memakai dua kolom agar seluruh informasi tetap muat tanpa scroll.
            final twoColumns =
                constraints.maxWidth > constraints.maxHeight &&
                constraints.maxWidth >= r.dp(_twoColumnMinWidth);
            final maxWidth = twoColumns
                ? r.maxContentWidth * 2 + columnGap
                : r.maxContentWidth;
            final contentWidth = math.max(
              0.0,
              math.min(constraints.maxWidth - horizontalPadding * 2, maxWidth),
            );
            final minHeight = math.max(
              0.0,
              constraints.maxHeight - topPadding - bottomPadding,
            );

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                topPadding,
                horizontalPadding,
                bottomPadding,
              ),
              child: Center(
                child: SizedBox(
                  width: contentWidth,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: IntrinsicHeight(
                      child: twoColumns
                          ? _buildTwoColumnBody(r, columnGap)
                          : _buildSingleColumnBody(r),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSingleColumnBody(Responsive r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        SizedBox(height: r.dp(14)),
        _buildCityPanel(r),
        SizedBox(height: r.dp(14)),
        _buildRivalPanels(r),
        SizedBox(height: r.dp(14)),
        _buildPlayerPanel(r),
        const Spacer(),
        _buildActions(),
      ],
    );
  }

  Widget _buildTwoColumnBody(Responsive r, double columnGap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        SizedBox(height: r.dp(14)),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCityPanel(r),
                    SizedBox(height: r.dp(14)),
                    _buildRivalPanels(r),
                  ],
                ),
              ),
              SizedBox(width: columnGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPlayerPanel(r),
                    const Spacer(),
                    _buildActions(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return GameHeader(
      onBack: _isProcessing ? null : () => Navigator.of(context).pop(),
      backTooltip: 'Kembali',
    );
  }

  Widget _buildSectionTitle(String title, String trailing, Responsive r) {
    return Padding(
      padding: EdgeInsets.only(bottom: r.dp(7)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: r.sp(20),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            trailing,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: r.sp(16),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityPanel(Responsive r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle(
          'Kondisi Kota',
          '${_game.round}/${GameConfig.maxRounds} Putaran',
          r,
        ),
        GamePanel(
          padding: EdgeInsets.symmetric(
            horizontal: r.dp(15),
            vertical: r.dp(10),
          ),
          child: Column(
            children: [
              _InfoRow(
                'Total Koin',
                AppFormatters.number(_game.totalCityCoins),
                r,
              ),
              _InfoRow('Jumlah Perusahaan', '${_game.activeCompanyCount}', r),
              _InfoRow('Jumlah Keeper', '${_game.activeKeeperCount}', r),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRivalPanels(Responsive r) {
    final rivals = _game.rivals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rivals.length; i++) ...[
          if (i > 0) SizedBox(height: r.dp(10)),
          _buildKeeperPanel(rivals[i], r),
        ],
      ],
    );
  }

  Widget _buildKeeperPanel(Keeper keeper, Responsive r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle(keeper.name, '', r),
        GamePanel(
          padding: EdgeInsets.symmetric(
            horizontal: r.dp(15),
            vertical: r.dp(9),
          ),
          child: Column(
            children: [
              _InfoRow('Jumlah Koin', AppFormatters.number(keeper.coins), r),
              _InfoRow('Reputasi', '${keeper.reputation}', r),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerPanel(Responsive r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle(_player.name, '', r),
        GamePanel(
          padding: EdgeInsets.symmetric(
            horizontal: r.dp(15),
            vertical: r.dp(10),
          ),
          child: Column(
            children: [
              _InfoRow('Jumlah Koin', AppFormatters.number(_player.coins), r),
              _InfoRow('Reputasi', '${_player.reputation}', r),
              _InfoRow('Jumlah Secret', '${_player.managedSecrets}', r),
              _InfoRow('Kapasitas Secret', '${_player.capacity}', r),
              _InfoRow(
                'Biaya Operasional',
                AppFormatters.number(_player.operationalCost),
                r,
              ),
              _InfoRow(
                'Risiko Kebocoran',
                AppFormatters.percent(_player.leakRisk),
                r,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    final continueButton = GameButton(
      onPressed: () => _openPreparation(restart: false),
      isLoading: _isProcessing,
      child: Text(_isResume ? 'Lanjut' : 'Mulai'),
    );

    if (!_isResume) return GameActionBar(buttons: [continueButton]);

    return GameActionBar(
      buttons: [
        GameButton(
          tone: GameButtonTone.accent,
          onPressed: _isProcessing ? null : _restartGame,
          child: const Text('Ulangi'),
        ),
        continueButton,
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, this.r);

  final String label;
  final String value;
  final Responsive r;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: r.dp(2)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: r.sp(13),
              ),
            ),
          ),
          SizedBox(width: r.dp(8)),
          Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}