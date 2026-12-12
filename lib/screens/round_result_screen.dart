import 'package:flutter/material.dart';

import '../models/round_report.dart';
import '../routes/game_routes.dart';
import '../services/game_config.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_header.dart';
import '../widgets/game_stepper.dart';
import '../widgets/info_panel.dart';
import '../widgets/round_report_panels.dart';
import '../widgets/session_frame.dart';
import '../widgets/session_status_bar.dart';
import 'session_screen_mixin.dart';

/// Layar hasil satu putaran sekaligus pemilihan jumlah Secret untuk putaran berikutnya
class RoundResultScreen extends StatefulWidget {
  const RoundResultScreen({super.key, required this.session});

  final GameSession session;

  @override
  State<RoundResultScreen> createState() => _RoundResultScreenState();
}

class _RoundResultScreenState extends State<RoundResultScreen>
    with WidgetsBindingObserver, SessionScreenMixin<RoundResultScreen> {
  late final GameState _game;
  late final GameRoundReport _report;
  late final int _round;
  late final int _maxOffers;
  late final List<int> _withdrawnByCount;

  late final TextEditingController _selectionController;
  late int _selectedCount;

  bool _isCompleting = false;

  @override
  GameSession get session => widget.session;

  @override
  bool get isSessionFinished => _isCompleting;

  @override
  void initState() {
    super.initState();
    _game = widget.session.game;
    _report = _game.report!;
    _round = _game.round;
    _maxOffers = _game.maxAcceptableOffers;
    _withdrawnByCount = [
      for (var i = 0; i <= _maxOffers; i++) _game.withdrawnCountFor(i),
    ];
    _selectedCount =
        (_game.pendingSelectionCount ?? _maxOffers).clamp(0, _maxOffers).toInt();
    _selectionController = TextEditingController(text: '$_selectedCount');
    setUpCountdown(GameConfig.resultDuration);
  }

  @override
  void dispose() {
    _selectionController.dispose();
    super.dispose();
  }

  // Waktu habis
  // jumlah Secret terakhir yang dipilih pemain menjadi ketetapan
  @override
  void onTimeout() {
    if (!mounted || _isCompleting || isLeaving) return;
    _completeSelection();
  }

  @override
  void onBeforeLeaveDialog() => _commitSelection();

  // Penyimpanan progres
  int _readSelection() {
    final typed = int.tryParse(_selectionController.text.trim());
    return (typed ?? _selectedCount).clamp(0, _maxOffers).toInt();
  }

  @override
  Future<void> persistProgress() {
    if (_isCompleting) return widget.session.save();
    _game.pendingSelectionCount = _readSelection();
    return saveSession();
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
    persistSilently();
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
    persistSilently();
  }

  // Input kosong mengembalikan ke pilihan terakhir
  void _commitSelection() => _applySelection(_readSelection());

  Future<void> _completeSelection() async {
    if (_isCompleting || isLeaving) return;
    final count = _readSelection();
    FocusScope.of(context).unfocus();
    // Rebuild dilakukan saat state permainan belum diubah
    setState(() {
      _isCompleting = true;
      isLeaving = true;
    });
    countdown?.pause();
    _game.completeResultSelection(count);
    try {
      await widget.session.save();
    } catch (error) {
      debugPrint('Progres gagal disimpan: $error');
    }
    if (!mounted) return;
    // Layar diganti tanpa menutup dialog keluar yang mungkin masih terbuka
    GameRoutes.replaceSession(context, widget.session);
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) requestLeave();
      },
      child: SessionFrame(
        session: session,
        header: GameHeader(
          onBack: _isCompleting ? null : requestLeave,
          backTooltip: 'Keluar',
          title: 'Hasil Putaran',
        ),
        statusBar: SessionStatusBar(
          timeLeft: timeLeft,
          isTimed: countdown != null,
          round: _round,
        ),
        children: [
          RoundOperationalPanel(
            report: _report,
            player: _game.player,
            selectedSecrets: _selectedCount,
            withdrawnSecrets: _withdrawnByCount[_selectedCount],
          ),
          SizedBox(height: r.dp(12)),
          RoundCityPanel(report: _report),
          SizedBox(height: r.dp(12)),
          _buildOfferPanel(r),
          const Spacer(),
          GameActionBar(
            buttons: [
              GameButton(
                onPressed: _isCompleting ? null : _completeSelection,
                child: const Text('Putaran Berikutnya'),
              ),
            ],
          ),
        ],
      ),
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
}