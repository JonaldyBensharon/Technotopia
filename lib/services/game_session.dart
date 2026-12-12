import 'package:flutter/foundation.dart';

import 'game_progress_store.dart';
import 'game_state.dart';

// Satu sesi permainan milik satu Keeper
class GameSession {
  GameSession(this.game);

  final GameState game;

  // Bernilai true selama kotak dialog validasi terbuka di atas layar sesi
  final ValueNotifier<bool> dialogOpen = ValueNotifier<bool>(false);

  // Bernilai true setelah pemain mengonfirmasi keluar pada dialog validasi
  final ValueNotifier<bool> exitRequested = ValueNotifier<bool>(false);

  String get keeperName => game.player.name;

  Future<void> save() => GameProgressStore.save(keeperName, game);

  // Menghapus progres setelah permainan berakhir
  Future<void> discard() => GameProgressStore.remove(keeperName);
}