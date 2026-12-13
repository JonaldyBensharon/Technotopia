import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/keeper_account.dart';
import '../repositories/game_progress_repository.dart';
import 'game_state.dart';

// Sumber akses ke progres permainan, dipisahkan berdasarkan ID akun Keeper
abstract final class GameProgressStore {
  static GameProgressRepository repository = LocalGameProgressRepository();

  // Bernilai false bila progres hanya bertahan selama aplikasi terbuka
  static bool get isDeviceStorageAvailable => repository.isPersistent;

  static Future<GameState?> load(KeeperAccount account) async {
    final raw = await repository.read(account.id);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format progres bukan objek JSON.');
      }
      final game = GameState.fromJson(decoded);
      if (game.player.name != account.name) {
        throw const FormatException('Identitas Keeper tidak cocok.');
      }
      return game;
    } catch (error) {
      debugPrint('Progres Keeper tidak valid dan diabaikan: $error');
      await repository.delete(account.id);
      return null;
    }
  }

  static Future<void> save(String accountId, GameState game) =>
      repository.write(accountId, jsonEncode(game.toJson()));

  static Future<void> remove(String accountId) => repository.delete(accountId);
}