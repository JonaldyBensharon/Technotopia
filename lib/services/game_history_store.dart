import '../models/game_record.dart';
import '../repositories/game_record_repository.dart';
import 'game_state.dart';

// Sumber akses utama ke catatan permainan yang telah selesai
// Repository diinisialisasi dari main()
abstract final class GameHistoryStore {
  static late GameRecordRepository repository;

  // Mencatat permainan yang sudah berakhir
  // Permainan yang belum berakhir diabaikan
  // permainan yang sama tidak tercatat dua kali
  static Future<void> record(String accountId, GameState game) async {
    final record = GameRecord.fromGame(game, accountId: accountId);
    if (record == null) return;

    // Kegagalan penyimpanan harus diteruskan ke pemanggil
    // Progres aktif tidak boleh dihapus sebelum hasil permainan dipastikan tersimpan di Firestore
    await repository.save(record);
  }

  // Seluruh catatan permainan yang telah selesai dari semua pemain
  static Future<List<GameRecord>> loadAll() => repository.fetchAll();
}