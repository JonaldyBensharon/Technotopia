// Sumber data progres permainan yang belum selesai, satu per akun Keeper
// Data berupa teks JSON hasil GameState.toJson()
abstract interface class GameProgressRepository {
  // null bila akun belum memiliki progres
  Future<String?> read(String accountId);

  Future<void> write(String accountId, String data);

  Future<void> delete(String accountId);
}