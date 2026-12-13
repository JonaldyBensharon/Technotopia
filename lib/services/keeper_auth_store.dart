import '../models/keeper_account.dart';
import '../repositories/keeper_auth_repository.dart';

// Sumber untuk akses autentikasi aplikasi
// Repository diinisialisasi dari main()
abstract final class KeeperAuthStore {
  static late KeeperAuthRepository repository;

  static Future<KeeperAccount?> currentAccount() => repository.currentAccount();

  static Future<KeeperAccount> signIn(String email, String password) =>
      repository.signIn(email, password);

  static Future<KeeperAccount> register({
    required String email,
    required String password,
    required String keeperName,
  }) async {
    try {
      return await repository.register(
        email: email,
        password: password,
        keeperName: keeperName,
      );
    } on KeeperAccountAlreadyExistsException {
      // Melindungi kondisi ketika Email didaftarkan dari perangkat lain
      // setelah pemeriksaan awal tetapi sebelum proses registrasi selesai
      return repository.signIn(email, password);
    }
  }

  static Future<KeeperAccount> completeProfile(String keeperName) =>
      repository.completeProfile(keeperName);

  static Future<void> sendPasswordResetEmail(String email) =>
      repository.sendPasswordResetEmail(email);

  static Future<void> signOut() => repository.signOut();
}