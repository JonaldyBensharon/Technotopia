import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../screens/elimination_result_screen.dart';
import '../screens/game_overview_screen.dart';
import '../screens/game_over_screen.dart';
import '../screens/preparation_screen.dart';
import '../screens/round_result_screen.dart';

// Satu sumber untuk berpindah antarlayar sesi permainan
abstract final class GameRoutes {
  // Layar sesi sesuai fase yang tersimpan
  static Route<void> session(GameSession session) {
    final game = session.game;
    if (game.isGameOver && game.gameEndedAt == null) {
      game.gameEndedAt = DateTime.now();
    }
    final Widget screen = game.isGameOver
        ? GameOverScreen(session: session)
        : switch (game.sessionPhase) {
            SessionPhase.result => RoundResultScreen(session: session),
            SessionPhase.eliminated =>
              EliminationResultScreen(session: session),
            SessionPhase.preparation => PreparationScreen(session: session),
          };
    return MaterialPageRoute<void>(builder: (_) => screen);
  }

  // Mengganti layar sesi yang sedang aktif dengan layar sesuai fase terbaru
  // kotak dialog yang masih terbuka di atasnya tetap terbuka.
  static void replaceSession(BuildContext context, GameSession session) {
    final navigator = Navigator.of(context);
    final current = ModalRoute.of(context);
    final next = GameRoutes.session(session);
    if (current == null) {
      navigator.pushReplacement(next);
    } else {
      navigator.replace(oldRoute: current, newRoute: next);
    }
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