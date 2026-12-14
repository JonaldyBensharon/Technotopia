import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/keeper.dart';
import '../models/game_models.dart';
import '../models/keeper_account.dart';
import '../services/game_config.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../services/game_history_store.dart';
import '../services/keeper_auth_store.dart';
import 'welcome_screen.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_dialog.dart';
import '../widgets/game_header.dart';
import '../widgets/info_panel.dart';
import '../routes/game_routes.dart';

// Layar informasi permainan sebelum memulai atau melanjutkan sesi permainan.
class GameOverviewScreen extends StatefulWidget {
  const GameOverviewScreen({
    super.key,
    required this.account,
    required this.game,
    required this.isResume,
  });

  // Permainan tersimpan milik akun, atau permainan baru bila belum ada
  GameOverviewScreen.fromProgress({
    Key? key,
    required KeeperAccount account,
    GameState? savedGame,
  }) : this(
          key: key,
          account: account,
          game: savedGame ?? GameState.initial(playerName: account.name),
          isResume: savedGame != null,
        );

  final KeeperAccount account;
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
  bool _isLoggingOut = false;

  Keeper get _player => _game.player;
  // Mode pengamat pada sesi persiapan menampilkan saingan setelah keputusan NPC
  List<Keeper> get _rivals =>
      !_player.isActive && _game.sessionPhase == SessionPhase.preparation
          ? _game.previewRivals()
          : _game.rivals;
  GameSession? _session;

  @override
  void initState() {
    super.initState();
    _game = widget.game;
    _isResume = widget.isResume;
  }

  @override
  void dispose() {
    _session?.removeListener(_refresh);
    super.dispose();
  }

  // Sesi terakhir yang dibuka dipantau agar data overview selalu aktual
  void _watchSession(GameSession session) {
    _session?.removeListener(_refresh);
    _session = session..addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _openPreparation({required bool restart}) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      if (restart) {
        // Pastikan hasil permainan lama tersimpan sebelum mengganti state
        await GameHistoryStore.record(widget.account.id, _game);
        if (!mounted) return;
        _game = GameState.initial(playerName: _player.name);
      }

      final session = GameSession(_game, widget.account);
      _watchSession(session);
      _game.startGame();

      // Permainan dianggap dimulai setelah progres pertamanya tersimpan
      await session.save();
      if (!mounted) return;
      setState(() => _isResume = true);
      await Navigator.of(context).push(GameRoutes.session(session));
    } catch (error, stackTrace) {
      debugPrint('Gagal membuka sesi persiapan: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Progres atau hasil permainan gagal disimpan. Periksa koneksi lalu coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _openStatistics() {
    Navigator.of(context).push(GameRoutes.statistics(widget.account));
  }

  Future<void> _confirmLogout() async {
    if (_isProcessing || _isLoggingOut) return;
    final confirmed = await showGameDialog<bool>(
      context,
      title: 'Keluar',
      message: 'Apakah Anda yakin ingin keluar dari akun Keeper ini?',
      leading: const GameDialogAction(
        child: Text('Batal'),
        tone: GameButtonTone.danger,
        value: false,
      ),
      trailing: const GameDialogAction(
        child: Text('Keluar'),
        tone: GameButtonTone.primary,
        value: true,
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await KeeperAuthStore.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );
    } catch (error, stackTrace) {
      debugPrint('Gagal keluar dari akun Keeper: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoggingOut = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Akun gagal dikeluarkan. Coba lagi.')),
        );
      }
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

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLogout();
      },
      child: Scaffold(
      body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Layar lebar memakai dua kolom agar seluruh informasi tetap muat tanpa scroll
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
                      child: twoColumns
                          ? _buildTwoColumnBody(r, columnGap)
                          : _buildSingleColumnBody(r),
                    ),
                  ),
                ),
              );
            },
          ),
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
        _buildCityPanel(),
        SizedBox(height: r.dp(14)),
        _buildRivalPanels(r),
        SizedBox(height: r.dp(14)),
        _buildPlayerPanel(),
        SizedBox(height: r.dp(24)),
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCityPanel(),
                  SizedBox(height: r.dp(14)),
                  _buildRivalPanels(r),
                ],
              ),
            ),
            SizedBox(width: columnGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildPlayerPanel(),
                  SizedBox(height: r.dp(24)),
                  _buildActions(),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return GameHeader(
      onBack: (_isProcessing || _isLoggingOut) ? null : _confirmLogout,
      backTooltip: 'Kembali',
      action: GameHeaderAction.statistics(
        onPressed: (_isProcessing || _isLoggingOut) ? null : _openStatistics,
      ),
    );
  }

  Widget _buildCityPanel() {
    return GameInfoPanel(
      title: 'Kondisi Kota',
      trailing: '${_game.round}/${GameConfig.maxRounds} Putaran',
      children: [
        GameInfoRow(
          label: 'Total Koin',
          value: AppFormatters.number(_game.totalCityCoins),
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

  Widget _buildRivalPanels(Responsive r) {
    final rivals = _rivals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rivals.length; i++) ...[
          if (i > 0) SizedBox(height: r.dp(10)),
          GameInfoPanel(
            title: rivals[i].name,
            children: [
              GameInfoRow(
                label: 'Jumlah Koin',
                value: AppFormatters.number(rivals[i].coins),
              ),
              GameInfoRow(label: 'Reputasi', value: '${rivals[i].reputation}'),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildPlayerPanel() {
    return GameInfoPanel(
      title: _player.name,
      children: [
        GameInfoRow(
          label: 'Jumlah Koin',
          value: AppFormatters.number(_player.coins),
        ),
        GameInfoRow(label: 'Reputasi', value: '${_player.reputation}'),
        GameInfoRow(
          label: 'Jumlah Secret',
          value: '${_game.currentManagedSecrets}',
        ),
        GameInfoRow(label: 'Kapasitas Secret', value: '${_player.capacity}'),
        GameInfoRow(
          label: 'Biaya Operasional',
          value: AppFormatters.number(
            GameConfig.operationalCost(_game.currentManagedSecrets),
          ),
        ),
        GameInfoRow(
          label: 'Risiko Kebocoran',
          value: AppFormatters.percent(_player.leakRisk),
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

    return GameChoiceBar(
      secondaryLabel: 'Ulangi',
      onSecondary: _isProcessing ? null : _restartGame,
      primaryLabel: 'Lanjut',
      onPrimary: () => _openPreparation(restart: false),
      isPrimaryLoading: _isProcessing,
    );
  }
}