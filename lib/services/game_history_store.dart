import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_models.dart';
import 'game_state.dart';

// Kategori penyebab permainan berakhir yang ditampilkan pada layar statistik
enum GameEndCategory {
  maxRoundsReached,
  noCompanyLeft,
  oneKeeperLeft,
  other,
}

// Ringkasan seluruh permainan yang telah diselesaikan
class GameHistorySummary {
  const GameHistorySummary(this.countByCategory);

  const GameHistorySummary.empty() : countByCategory = const {};

  final Map<GameEndCategory, int> countByCategory;

  int get totalGames =>
      countByCategory.values.fold(0, (sum, count) => sum + count);

  int countOf(GameEndCategory category) => countByCategory[category] ?? 0;

  // Proporsi 0 sampai 1, bernilai 0 bila belum ada permainan yang selesai
  double proportionOf(GameEndCategory category) {
    final total = totalGames;
    if (total == 0) return 0;
    return countOf(category) / total;
  }
}

// Penyimpanan lokal riwayat permainan yang telah selesai
// Data bersifat global untuk perangkat dan tidak ikut terhapus ketika progres Keeper dihapus
class GameHistoryStore {
  GameHistoryStore._();

  static const String _storageKey = 'technotopia.history';

  static SharedPreferences? _preferences;
  static bool _deviceStorageAvailable = true;

  // Salinan di memori dipakai bila penyimpanan perangkat tidak tersedia
  static String? _memoryCache;

  // Kategori untuk setiap penyebab permainan berakhir
  // Keeper yang tereliminasi semua dan pemain yang berhenti masuk ke kategori lainnya
  static GameEndCategory categoryOf(GameEndReason reason) => switch (reason) {
        GameEndReason.maxRoundsReached => GameEndCategory.maxRoundsReached,
        GameEndReason.economicCollapse => GameEndCategory.noCompanyLeft,
        GameEndReason.lastKeeperStanding => GameEndCategory.oneKeeperLeft,
        GameEndReason.allKeepersEliminated ||
        GameEndReason.playerKeeperStopped =>
          GameEndCategory.other,
      };

  // Identitas satu permainan: nama Keeper dan waktu mulai
  // Dipakai agar permainan yang sama tidak tercatat dua kali
  static String _gameIdOf(GameState game) {
    final startedAt = game.gameStartedAt ?? game.gameEndedAt;
    return '${game.player.name.trim().toLowerCase()}|'
        '${startedAt?.toIso8601String() ?? 'unknown'}';
  }

  // Mencatat permainan yang sudah berakhir, aman dipanggil berulang kali
  static Future<void> record(GameState game) async {
    final reason = game.gameEndReason;
    if (reason == null) return;

    final entries = await _readEntries();
    final id = _gameIdOf(game);
    if (entries.any((entry) => entry['id'] == id)) return;

    entries.add({
      'id': id,
      'category': categoryOf(reason).name,
      'endedAt': (game.gameEndedAt ?? DateTime.now()).toIso8601String(),
    });
    await _writeEntries(entries);
  }

  static Future<GameHistorySummary> loadSummary() async {
    final entries = await _readEntries();
    final counts = <GameEndCategory, int>{};
    for (final entry in entries) {
      final name = entry['category'];
      // Nama kategori yang tidak dikenal dihitung sebagai kategori lainnya
      final category = GameEndCategory.values.firstWhere(
        (value) => value.name == name,
        orElse: () => GameEndCategory.other,
      );
      counts[category] = (counts[category] ?? 0) + 1;
    }
    return GameHistorySummary(counts);
  }

  static Future<SharedPreferences?> _deviceStorage() async {
    if (!_deviceStorageAvailable) return null;
    final cached = _preferences;
    if (cached != null) return cached;

    try {
      return _preferences = await SharedPreferences.getInstance();
    } catch (error) {
      _deviceStorageAvailable = false;
      debugPrint('Penyimpanan riwayat tidak dapat digunakan: $error');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> _readEntries() async {
    String? raw = _memoryCache;
    if (raw == null) {
      final preferences = await _deviceStorage();
      try {
        raw = preferences?.getString(_storageKey);
      } catch (error) {
        debugPrint('Riwayat permainan tidak dapat dibaca: $error');
      }
    }
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (error) {
      debugPrint('Riwayat permainan tidak valid dan diabaikan: $error');
      return [];
    }
  }

  static Future<void> _writeEntries(List<Map<String, dynamic>> entries) async {
    final raw = jsonEncode(entries);
    _memoryCache = raw;

    final preferences = await _deviceStorage();
    if (preferences == null) return;
    try {
      await preferences.setString(_storageKey, raw);
    } catch (error) {
      _deviceStorageAvailable = false;
      debugPrint('Riwayat permainan gagal disimpan: $error');
    }
  }
}
