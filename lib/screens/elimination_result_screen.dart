import 'package:flutter/material.dart';

import '../models/round_report.dart';
import '../routes/game_routes.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_header.dart';
import '../widgets/info_panel.dart';
import '../widgets/round_report_panels.dart';
import '../widgets/session_frame.dart';
import '../widgets/session_status_bar.dart';
import 'session_screen_mixin.dart';

// Hasil putaran khusus ketika Keeper pemain berhenti beroperasi
class EliminationResultScreen extends StatefulWidget {
  const EliminationResultScreen({super.key, required this.session});

  final GameSession session;

  @override
  State<EliminationResultScreen> createState() =>
      _EliminationResultScreenState();
}

class _EliminationResultScreenState extends State<EliminationResultScreen>
    with WidgetsBindingObserver, SessionScreenMixin<EliminationResultScreen> {
  late final GameState _game;
  late final GameRoundReport _report;

  bool _isProcessing = false;

  @override
  GameSession get session => widget.session;

  @override
  bool get isSessionFinished => _isProcessing;

  @override
  void initState() {
    super.initState();
    _game = widget.session.game;
    _report = _game.report!;
  }

  @override
  Future<void> persistProgress() => widget.session.save();

  // Mengakhiri permainan
  // progres dihapus dan pemain kembali ke overview awal untuk dapat memulai permainan baru
  Future<void> _endGame() async {
    if (_isProcessing || isLeaving) return;
    setState(() => _isProcessing = true);
    isLeaving = true;

    _game.endAfterPlayerElimination();
    try {
      await widget.session.save();
    } catch (error) {
      debugPrint('Progres gagal disimpan: $error');
    }
    if (!mounted) return;
    GameRoutes.replaceSession(context, widget.session);
  }

  Future<void> _continueAsObserver() async {
    if (_isProcessing || isLeaving) return;
    setState(() => _isProcessing = true);
    isLeaving = true;

    _game.continueAsObserver();
    try {
      await widget.session.save();
    } catch (error) {
      debugPrint('Progres gagal disimpan: $error');
    }
    if (!mounted) return;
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
          onBack: _isProcessing ? null : requestLeave,
          backTooltip: 'Keluar',
          title: 'Hasil Putaran',
        ),
        // Timer dimatikan pada layar ini
        statusBar: SessionStatusBar(
          timeLeft: Duration.zero,
          isTimed: false,
          round: _report.round,
        ),
        children: [
          const GameNoticePanel(
            title: 'Keeper Anda Berhenti Beroperasi',
            message: 'Anda dapat mengakhiri permainan atau melanjutkan putaran sebagai pengamat.',
          ),
          SizedBox(height: r.dp(12)),
          RoundOperationalPanel(report: _report, player: _game.player),
          SizedBox(height: r.dp(12)),
          RoundCityPanel(report: _report),
          const Spacer(),
          GameChoiceBar(
            secondaryLabel: 'Akhiri Permainan',
            onSecondary: _isProcessing ? null : _endGame,
            primaryLabel: 'Lanjutkan Putaran',
            onPrimary: _isProcessing ? null : _continueAsObserver,
          ),
        ],
      ),
    );
  }
}