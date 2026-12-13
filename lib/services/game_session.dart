import 'package:flutter/foundation.dart';

import '../models/keeper_account.dart';
import 'game_history_store.dart';
import 'game_progress_store.dart';
import 'game_state.dart';

// Satu sesi permainan milik satu Keeper
class GameSession extends ChangeNotifier {
  GameSession(this.game, this.account);

  final GameState game;
  final KeeperAccount account;

  // Bernilai true selama kotak dialog validasi terbuka di atas layar sesi
  final ValueNotifier<bool> dialogOpen = ValueNotifier<bool>(false);

  // Bernilai true setelah pemain mengonfirmasi keluar pada dialog validasi
  final ValueNotifier<bool> exitRequested = ValueNotifier<bool>(false);

  Future<void> save() {
    notifyListeners();
    return GameProgressStore.save(account.id, game);
  }

  // Mencatat hasil permainan yang telah berakhir ke riwayat statistik
  // permainan yang belum berakhir diabaikan
  Future<void> recordResult() => GameHistoryStore.record(account.id, game);

  // Menghapus progres setelah permainan berakhir
  // Hasil permainan dicatat lebih dulu agar tidak hilang bersama progres
  Future<void> discard() async {
    await recordResult();
    await GameProgressStore.remove(account.id);
  }
}