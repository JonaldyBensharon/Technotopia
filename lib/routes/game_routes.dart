import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../screens/elimination_result_screen.dart';
import '../screens/game_overview_screen.dart';
import '../screens/game_over_screen.dart';
import '../screens/preparation_screen.dart';
import '../screens/round_result_screen.dart';
import '../screens/statistics_screen.dart';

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

  // Layar Statistik: seluruh pemain dan Keeper yang sedang masuk
  static Route<void> statistics(String keeperName) {
    return MaterialPageRoute<void>(
      builder: (_) => StatisticsScreen(keeperName: keeperName),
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

  // Pemain yang tereliminasi mengakhiri permainan
  // Permainan ditandai berakhir dan disimpan, lalu pemain melihat layar permainan berakhir
  // Progres baru dihapus saat pemain menekan tombol kembali pada layar tersebut
  static Future<void> endEliminatedGame(
    BuildContext context,
    GameSession session,
  ) async {
    session.game.endAfterElimination();
    try {
      await session.save();
    } catch (error) {
      debugPrint('Progres gagal disimpan: $error');
    }
    if (!context.mounted) return;
    replaceSession(context, session);
  }

  // Mengakhiri sesi
  // progres dihapus lalu pemain kembali ke overview permainan baru
  // Dipakai pada tombol kembali di layar permainan berakhir
  static Future<void> returnToNewGameOverview(
    BuildContext context,
    GameSession session,
  ) async {
    final navigator = Navigator.of(context);
    final keeperName = session.keeperName;
    try {
      await session.discard();
    } catch (error) {
      debugPrint('Progres gagal dihapus: $error');
    }
    navigator.pushAndRemoveUntil(
      newGameOverview(keeperName),
      (route) => route.isFirst,
    );
  }
}