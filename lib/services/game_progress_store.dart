import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_state.dart';

// Penyimpanan lokal yang dipisahkan berdasarkan nama Keeper
class GameProgressStore {
  GameProgressStore._();

  static const String _keyPrefix = 'technotopia.progress.';
  static const String _lastKeeperKey = 'technotopia.lastKeeper';

  static final Map<String, String> _memoryCache = {};
  static SharedPreferences? _preferences;
  static bool _deviceStorageAvailable = true;

  // Bernilai false bila penyimpanan perangkat (plugin) gagal digunakan
  static bool get isDeviceStorageAvailable => _deviceStorageAvailable;

  // Identitas akun sederhana: nama Keeper tanpa spasi tepi, tidak peka huruf besar
  static String accountIdOf(String keeperName) =>
      keeperName.trim().toLowerCase();

  static String _keyFor(String keeperName) =>
      '$_keyPrefix${accountIdOf(keeperName)}';

  static Future<GameState?> load(String keeperName) async {
    final key = _keyFor(keeperName);
    final raw = await _readRaw(key);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format progres bukan objek JSON.');
      }
      final game = GameState.fromJson(decoded);
      if (accountIdOf(game.player.name) != accountIdOf(keeperName)) {
        throw const FormatException('Identitas Keeper tidak cocok.');
      }
      return game;
    } catch (error) {
      debugPrint('Progres Keeper tidak valid dan diabaikan: $error');
      await _removeRaw(key);
      return null;
    }
  }

  static Future<void> save(String keeperName, GameState game) async {
    final key = _keyFor(keeperName);
    final raw = jsonEncode(game.toJson());
    _memoryCache[key] = raw;

    // Penanda sesi terakhir agar tombol lanjut tampil di layar sambutan
    final marker = keeperName.trim();
    _memoryCache[_lastKeeperKey] = marker;

    final preferences = await _deviceStorage();
    if (preferences == null) return;
    try {
      final saved = await preferences.setString(key, raw);
      if (!saved) debugPrint('Progres Keeper tidak tersimpan pada perangkat.');
      await preferences.setString(_lastKeeperKey, marker);
    } catch (error, stackTrace) {
      _markDeviceStorageUnavailable(error, stackTrace);
    }
  }

  static Future<void> remove(String keeperName) async {
    await _removeRaw(_keyFor(keeperName));
    final marker = await _readRaw(_lastKeeperKey);
    if (marker != null &&
        marker.isNotEmpty &&
        accountIdOf(marker) == accountIdOf(keeperName)) {
      await _removeRaw(_lastKeeperKey);
    }
  }

  // Nama Keeper dari sesi terakhir yang masih dapat dilanjutkan
  // Mengembalikan null dan membersihkan penanda bila progres sudah tidak ada
  static Future<String?> lastPlayableKeeper() async {
    final marker = await _readRaw(_lastKeeperKey);
    if (marker == null || marker.isEmpty) return null;
    final game = await load(marker);
    if (game == null) {
      await _removeRaw(_lastKeeperKey);
      return null;
    }
    return game.player.name;
  }

  static Future<SharedPreferences?> _deviceStorage() async {
    if (!_deviceStorageAvailable) return null;
    final cached = _preferences;
    if (cached != null) return cached;

    try {
      return _preferences = await SharedPreferences.getInstance();
    } catch (error, stackTrace) {
      // Contoh: MissingPluginException bila plugin belum ikut ter-build
      _markDeviceStorageUnavailable(error, stackTrace);
      return null;
    }
  }

  static void _markDeviceStorageUnavailable(
    Object error,
    StackTrace stackTrace,
  ) {
    _deviceStorageAvailable = false;
    debugPrint('Penyimpanan perangkat tidak dapat digunakan: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  static Future<String?> _readRaw(String key) async {
    final cached = _memoryCache[key];
    if (cached != null) return cached;

    final preferences = await _deviceStorage();
    if (preferences == null) return null;
    try {
      final raw = preferences.getString(key);
      if (raw != null) _memoryCache[key] = raw;
      return raw;
    } catch (error) {
      // Nilai bertipe lain pada kunci progres dianggap rusak
      debugPrint('Data progres tidak dapat dibaca: $error');
      await _removeRaw(key);
      return null;
    }
  }

  static Future<void> _removeRaw(String key) async {
    _memoryCache.remove(key);
    final preferences = await _deviceStorage();
    if (preferences == null) return;
    try {
      await preferences.remove(key);
    } catch (error, stackTrace) {
      _markDeviceStorageUnavailable(error, stackTrace);
    }
  }
}