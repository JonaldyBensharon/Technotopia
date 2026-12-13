import '../models/keeper_account.dart';

// Kontrak autentikasi Keeper
abstract interface class KeeperAuthRepository {
  Future<KeeperAccount?> currentAccount();

  // Akun baru langsung berada dalam keadaan masuk
  Future<KeeperAccount> register({
    required String email,
    required String password,
    required String keeperName,
  });

  Future<KeeperAccount> signIn(String email, String password);

  Future<KeeperAccount> completeProfile(String keeperName);

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
}

class KeeperAccountAlreadyExistsException implements Exception {}

class KeeperAccountNotFoundException implements Exception {}

class KeeperWrongPasswordException implements Exception {}

class KeeperProfileMissingException implements Exception {}