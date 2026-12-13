import 'package:flutter/foundation.dart';

import '../models/game_record.dart';
import '../repositories/game_record_repository.dart';
import 'game_state.dart';

// Sumber akses utama ke catatan permainan yang telah selesai
abstract final class GameHistoryStore {
  static GameRecordRepository repository = LocalGameRecordRepository();

  // Mencatat permainan yang sudah berakhir
  // Permainan yang belum berakhir diabaikan
  // permainan yang sama tidak tercatat dua kali
  static Future<void> record(String accountId, GameState game) async {
    try {
      final record = GameRecord.fromGame(game, accountId: accountId);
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
  static Future<List<GameRecord>> loadForAccount(String accountId) =>
      repository.fetchForAccount(accountId);
}