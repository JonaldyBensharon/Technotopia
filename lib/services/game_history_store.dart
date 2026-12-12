import 'package:flutter/foundation.dart';

import '../models/game_record.dart';
import '../repositories/game_record_repository.dart';
import 'game_state.dart';

// Pintu akses tunggal ke catatan permainan yang telah selesai
// Data bersifat global untuk perangkat (seluruh Keeper) dan tidak ikut terhapus
// ketika progres Keeper dihapus
// Nama Keeper berperan sebagai akun sederhana yang mengikat catatan
//
// Integrasi backend: ganti repository dengan implementasi yang memanggil server
// cth: GameHistoryStore.repository = BackendGameRecordRepository(); pada main()
abstract final class GameHistoryStore {
  static GameRecordRepository repository = LocalGameRecordRepository();

  // Mencatat permainan yang sudah berakhir
  // Permainan yang belum berakhir diabaikan
  // permainan yang sama tidak tercatat dua kali
  // Kegagalan dicatat pada log dan tidak mengganggu alur permainan
  static Future<void> record(GameState game) async {
    try {
      final record = GameRecord.fromGame(game);
      if (record == null) return;
      await repository.save(record);
    } catch (error, stackTrace) {
      debugPrint('Riwayat permainan gagal dicatat: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // Seluruh catatan permainan yang telah selesai dari semua pemain
  static Future<List<GameRecord>> loadAll() => repository.fetchAll();

  // Catatan permainan yang telah selesai milik satu akun Keeper
  static Future<List<GameRecord>> loadForKeeper(String keeperName) =>
      repository.fetchForKeeper(keeperName);
}