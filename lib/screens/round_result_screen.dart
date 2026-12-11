import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/round_report.dart';
import '../services/game_config.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../services/session_countdown.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_dialog.dart';
import '../widgets/game_header.dart';
import '../widgets/game_panel.dart';
import '../widgets/game_stepper.dart';
import '../widgets/info_panel.dart';
import '../widgets/session_status_bar.dart';
import '../routes/game_routes.dart';

/// Layar hasil satu putaran sekaligus pemilihan jumlah Secret untuk putaran berikutnya
class RoundResultScreen extends StatefulWidget {
  const RoundResultScreen({super.key, required this.session});

  final GameSession session;

  @override
  State<RoundResultScreen> createState() => _RoundResultScreenState();
}

class _RoundResultScreenState extends State<RoundResultScreen>
    with WidgetsBindingObserver {
  late final GameState _game;
  late final GameRoundReport _report;
  late final int _round;
  late final bool _isGameOver;
  late final String _gameOverMessage;
  late final int _maxOffers;
  late final List<int> _withdrawnByCount;

  late final TextEditingController _selectionController;
  late int _selectedCount;

  SessionCountdown? _countdown;
  Duration _timeLeft = Duration.zero;
  bool _isCompleting = false;
  bool _isLeaving = false;
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = widget.session.game;
    _report = _game.report!;
    _round = _game.round;
    _isGameOver = _game.isGameOver;
    _gameOverMessage = _game.gameOverMessage;
    _maxOffers = _game.maxAcceptableOffers;
    _withdrawnByCount = [
      for (var i = 0; i <= _maxOffers; i++) _game.withdrawnCountFor(i),
    ];
    _selectedCount =
        (_game.pendingSelectionCount ?? _maxOffers).clamp(0, _maxOffers).toInt();
    _selectionController = TextEditingController(text: '$_selectedCount');
    _setUpCountdown();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdown?.dispose();
    _selectionController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_isLeaving && !_isCompleting) _countdown?.start();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _countdown?.pause();
      _saveSilently();
    }
  }

  void _setUpCountdown() {
    if (!_game.isTimedRound || _isGameOver) return;
    final initial = _game.timerStartFor(GameConfig.resultDuration);
    _timeLeft = initial;
    _countdown = SessionCountdown(
      initial: initial,
      onTick: (left) {
        if (mounted) setState(() => _timeLeft = left);
      },
      onFinished: _onTimeout,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isLeaving && !_isCompleting) _countdown?.start();
    });
  }

  // Waktu habis
  // jumlah Secret terakhir yang dipilih pemain menjadi ketetapan
  void _onTimeout() {
    if (!mounted || _isCompleting || _isLeaving) return;
    if (_isDialogOpen) Navigator.of(context).pop();
    _completeSelection();
  }

  // Penyimpanan progres
  int _readSelection() {
    final typed = int.tryParse(_selectionController.text.trim());
    return (typed ?? _selectedCount).clamp(0, _maxOffers).toInt();
  }

  Future<void> _save() async {
    if (!_isCompleting) {
      _game.pendingSelectionCount = _readSelection();
      final timer = _countdown;
      if (timer != null) {
        _game.remainingTimerMilliseconds = timer.remaining.inMilliseconds;
      }
    }
    await widget.session.save();
  }

  void _saveSilently() {
    unawaited(_save().catchError((_) {}));
  }

  // Pilihan jumlah Secret
  void _applySelection(int value) {
    if (_isCompleting) return;
    final next = value.clamp(0, _maxOffers).toInt();
    setState(() {
      _selectedCount = next;
      _selectionController.text = '$next';
      _game.pendingSelectionCount = next;
    });
    _saveSilently();
  }

  // Input langsung
  void _onSelectionTyped(String text) {
    if (_isCompleting) return;
    final typed = int.tryParse(text.trim());
    if (typed == null) return;
    final next = typed.clamp(0, _maxOffers).toInt();
    setState(() {
      _selectedCount = next;
      _game.pendingSelectionCount = next;
    });
    _saveSilently();
  }

  // Input kosong mengembalikan ke pilihan terakhir
  void _commitSelection() => _applySelection(_readSelection());

  Future<void> _onBackPressed() async {
    if (_isLeaving || _isCompleting) return;
    if (_isGameOver) {
      await _finishGame();
      return;
    }
    if (_isDialogOpen) return;

    FocusScope.of(context).unfocus();
    _commitSelection();

    // Dialog tidak menghentikan timer
    _isDialogOpen = true;
    bool leave;
    try {
      leave = await showLeaveSessionDialog(
        context,
        timerRunning: _countdown != null,
      );
    } finally {
      _isDialogOpen = false;
    }
    if (!leave || !mounted || _isLeaving || _isCompleting) return;

    // Timer dihentikan sebelum sisa waktunya disimpan
    _isLeaving = true;
    _countdown?.pause();
    try {
      await _save();
    } catch (_) {
      _isLeaving = false;
      _countdown?.start();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progres gagal disimpan. Coba keluar kembali.')),
        );
      }
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _completeSelection() async {
    if (_isCompleting || _isLeaving || _isGameOver) return;
    final count = _readSelection();
    FocusScope.of(context).unfocus();
    // Rebuild dilakukan saat state permainan belum diubah
    setState(() {
      _isCompleting = true;
      _isLeaving = true;
    });
    _countdown?.pause();
    _game.completeResultSelection(count);
    try {
      await widget.session.save();
    } catch (error) {
      debugPrint('Progres gagal disimpan: $error');
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(GameRoutes.session(widget.session));
  }

  // Permainan selesai: progres dihapus dan pemain kembali ke overview awal
  Future<void> _finishGame() async {
    if (_isLeaving) return;
    setState(() => _isLeaving = true);
    final keeperName = widget.session.keeperName;
    try {
      await widget.session.discard();
    } catch (error) {
      debugPrint('Progres gagal dihapus: $error');
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      GameRoutes.newGameOverview(keeperName),
      (route) => route.isFirst,
    );
  }

  Color _deltaColor(int delta) {
    if (delta > 0) return AppColors.success;
    if (delta < 0) return AppColors.error;
    return AppColors.primary;
  }

  String _signed(int value) => value > 0
      ? '+${AppFormatters.number(value)}'
      : value < 0
          ? AppFormatters.number(value)
          : '0';

  String _cost(int value) =>
      value == 0 ? '0 Koin' : '-${AppFormatters.number(value)} Koin';

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final horizontal = r.dp(16);
    final top = r.dp(8);
    final bottom = r.dp(12);
    final width = math
        .min(r.maxContentWidth, MediaQuery.sizeOf(context).width - horizontal * 2)
        .toDouble();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackPressed();
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom),
              child: Center(
                child: SizedBox(
                  width: width,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          math.max(0.0, constraints.maxHeight - top - bottom),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GameHeader(
                            onBack: _isCompleting ? null : _onBackPressed,
                            backTooltip: _isGameOver ? 'Selesai' : 'Keluar',
                            title: 'Hasil Putaran',
                          ),
                          SizedBox(height: r.dp(6)),
                          if (_isGameOver)
                            ..._buildGameOver(r)
                          else ...[
                            SessionStatusBar(
                              timeLeft: _timeLeft,
                              isTimed: _countdown != null,
                              round: _round,
                            ),
                            SizedBox(height: r.dp(12)),
                            _buildOperationalPanel(),
                            SizedBox(height: r.dp(12)),
                            _buildCityPanel(),
                            SizedBox(height: r.dp(12)),
                            _buildOfferPanel(r),
                            const Spacer(),
                            GameActionBar(
                              buttons: [
                                GameButton(
                                  onPressed:
                                      _isCompleting ? null : _completeSelection,
                                  child: const Text('Putaran Berikutnya'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOperationalPanel() {
    final report = _report;
    final player = _game.player;
    final netCoins = player.coins - report.playerCoinsStart;
    final reputationChange = player.reputation - report.playerReputationStart;
    final withdrawn = _withdrawnByCount[_selectedCount];
    final managedChange = _selectedCount - report.playerManagedStart;

    return GameInfoPanel(
      title: 'Data Operasional',
      children: [
        GameInfoRow(
          label: 'Pendapatan',
          value: '${_signed(report.playerRevenue)} Koin',
          valueColor: _deltaColor(report.playerRevenue),
        ),
        GameInfoRow(
          label: 'Biaya Operasional',
          value: _cost(report.playerOperationalCost),
          valueColor: report.playerOperationalCost == 0
              ? AppColors.primary
              : AppColors.error,
        ),
        GameInfoRow(
          label: 'Secret Bocor',
          value: '${report.leakedSecrets}',
          valueColor:
              report.leakedSecrets == 0 ? AppColors.primary : AppColors.error,
        ),
        GameInfoRow(
          label: 'Secret Ditarik',
          value: '$withdrawn',
          valueColor: withdrawn == 0 ? AppColors.primary : AppColors.error,
        ),
        GameInfoRow(
          label: 'Jumlah Secret',
          value: '${report.playerManagedStart} → $_selectedCount',
          valueColor: _deltaColor(managedChange),
        ),
        GameInfoRow(
          label: 'Biaya Kompensasi',
          value: _cost(report.playerCompensation),
          valueColor: report.playerCompensation == 0
              ? AppColors.primary
              : AppColors.error,
        ),
        GameInfoRow(
          label: 'Reputasi',
          value: '${report.playerReputationStart} → ${player.reputation}',
          valueColor: _deltaColor(reputationChange),
        ),
        GameInfoRow(
          label: 'Saldo',
          value: '${AppFormatters.number(report.playerCoinsStart)} → '
              '${AppFormatters.number(player.coins)} Koin',
          valueColor: _deltaColor(netCoins),
        ),
      ],
    );
  }

  Widget _buildCityPanel() {
    final report = _report;
    return GameInfoPanel(
      title: 'Statistik Kota',
      children: [
        GameInfoRow(
          label: 'Total Koin',
          value: '+${AppFormatters.number(report.cityProduction)}',
          valueColor:
              report.cityProduction == 0 ? AppColors.primary : AppColors.success,
        ),
        GameInfoRow(
          label: 'Jumlah Perusahaan',
          value: '${report.activeCompanies}',
        ),
        GameInfoRow(label: 'Jumlah Keeper', value: '${report.activeKeepers}'),
      ],
    );
  }

  Widget _buildOfferPanel(Responsive r) {
    final operationalCost = GameConfig.operationalCost(_selectedCount);

    return GameInfoPanel(
      title: 'Tawaran Secret',
      children: [
        Text(
          'Jumlah Secret',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(14),
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: r.dp(6)),
        GameNumberStepper(
          controller: _selectionController,
          enabled: !_isCompleting,
          maxValue: _maxOffers,
          decreaseTooltip: 'Kurangi Secret',
          increaseTooltip: 'Tambah Secret',
          onDecrease:
              _selectedCount > 0 ? () => _applySelection(_selectedCount - 1) : null,
          onIncrease: _selectedCount < _maxOffers
              ? () => _applySelection(_selectedCount + 1)
              : null,
          onChanged: _onSelectionTyped,
          onCommit: _commitSelection,
        ),
        SizedBox(height: r.dp(8)),
        GameInfoRow(
          label: 'Biaya Operasional',
          value: '${GameConfig.baseOperationalCost} + '
              '(${GameConfig.operationalCostPerSecret * _selectedCount}) = '
              '$operationalCost Koin',
          valueColor: AppColors.error,
        ),
      ],
    );
  }

  List<Widget> _buildGameOver(Responsive r) => [
        SizedBox(height: r.dp(12)),
        GamePanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Permainan Berakhir',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: r.sp(20),
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: r.dp(10)),
              Text(
                _gameOverMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: r.sp(14),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        GameActionBar(
          buttons: [
            GameButton(
              onPressed: _isLeaving ? null : _finishGame,
              child: const Text('Selesai'),
            ),
          ],
        ),
      ];
}