import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../repositories/game_progress_repository.dart';
import 'game_state.dart';

// Pintu akses tunggal ke progres permainan, dipisahkan berdasarkan nama Keeper
//
// Integrasi backend: ganti repository dengan implementasi yang memanggil server
// pada main()
abstract final class GameProgressStore {
  static GameProgressRepository repository = LocalGameProgressRepository();

  // Bernilai false bila progres hanya bertahan selama aplikasi terbuka
  static bool get isDeviceStorageAvailable => repository.isPersistent;

  // Identitas akun sederhana: nama Keeper tanpa spasi tepi, tidak peka huruf besar
  static String accountIdOf(String keeperName) =>
      keeperName.trim().toLowerCase();

  static Future<GameState?> load(String keeperName) async {
    final accountId = accountIdOf(keeperName);
    final raw = await repository.read(accountId);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format progres bukan objek JSON.');
      }
      final game = GameState.fromJson(decoded);
      if (accountIdOf(game.player.name) != accountId) {
        throw const FormatException('Identitas Keeper tidak cocok.');
      }
      return game;
    } catch (error) {
      debugPrint('Progres Keeper tidak valid dan diabaikan: $error');
      await repository.delete(accountId);
      return null;
    }
  }

  static Future<void> save(String keeperName, GameState game) =>
      repository.write(accountIdOf(keeperName), jsonEncode(game.toJson()));

  static Future<void> remove(String keeperName) =>
      repository.delete(accountIdOf(keeperName));
}