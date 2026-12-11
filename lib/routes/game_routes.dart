import 'package:flutter/material.dart';

import '../services/game_session.dart';
import '../services/game_state.dart';
import '../screens/game_overview_screen.dart';
import '../screens/preparation_screen.dart';
import '../screens/round_result_screen.dart';

// Satu sumber untuk berpindah antarlayar sesi permainan
abstract final class GameRoutes {
  // Layar sesi sesuai fase yang tersimpan, yaitu persiapan atau hasil putaran
  static Route<void> session(GameSession session) {
    final isResult = session.game.sessionPhase == 'result';
    return MaterialPageRoute<void>(
      builder: (_) => isResult
          ? RoundResultScreen(session: session)
          : PreparationScreen(session: session),
    );
  }

  // Layar overview untuk permainan baru dengan tombol "Mulai"
  static Route<void> newGameOverview(String keeperName) {
    return MaterialPageRoute<void>(
      builder: (_) => GameOverviewScreen(
        game: GameState.initial(playerName: keeperName),
        isResume: false,
      ),
    );
  }
}