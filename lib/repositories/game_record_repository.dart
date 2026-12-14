import '../models/game_record.dart';

// Sumber data catatan permainan yang telah selesai
// Hanya berisi catatan pemain manusia
// Keeper NPC tidak pernah dicatat
abstract interface class GameRecordRepository {
  // Menyimpan satu catatan
  // Catatan dengan id yang sama tidak boleh tercatat dua kali
  Future<void> save(GameRecord record);

  // Seluruh catatan dari semua pemain
  Future<List<GameRecord>> fetchAll();
}