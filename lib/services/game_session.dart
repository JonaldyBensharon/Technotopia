import 'game_progress_store.dart';
import 'game_state.dart';

// Satu sesi permainan milik satu Keeper
class GameSession {
  GameSession(this.game);

  final GameState game;

  String get keeperName => game.player.name;

  Future<void> save() => GameProgressStore.save(keeperName, game);

  // Menghapus progres setelah permainan berakhir
  Future<void> discard() => GameProgressStore.remove(keeperName);
}