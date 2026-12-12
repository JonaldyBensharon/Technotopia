import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_record.dart';

// Sumber data catatan permainan yang telah selesai
// Hanya berisi catatan pemain manusia; Keeper NPC tidak pernah dicatat
// Implementasi lokal dipakai saat ini. Integrasi backend cukup membuat kelas
// baru yang memenuhi kontrak ini lalu memasangnya pada GameHistoryStore.repository
abstract interface class GameRecordRepository {
  // Menyimpan satu catatan
  // Catatan dengan id yang sama tidak boleh tercatat dua kali
  Future<void> save(GameRecord record);

  // Seluruh catatan dari semua pemain
  Future<List<GameRecord>> fetchAll();

  // Catatan milik satu akun Keeper
  // Akun dikenali dari nama Keeper (lihat GameProgressStore.accountIdOf)
  Future<List<GameRecord>> fetchForKeeper(String keeperName);
}

// Penyimpanan lokal pada perangkat
// Salinan di memori dipakai bila penyimpanan perangkat tidak tersedia
class LocalGameRecordRepository implements GameRecordRepository {
  LocalGameRecordRepository();

  static const String _storageKey = 'technotopia.gameRecords';

  SharedPreferences? _preferences;
  bool _deviceStorageAvailable = true;
  String? _memoryCache;

  // Operasi baca-ubah-tulis dijalankan satu per satu agar tidak saling menimpa
  Future<void> _tail = Future<void>.value();

  @override
  Future<void> save(GameRecord record) => _serialized(() async {
        final records = await _readAll();
        if (records.any((existing) => existing.id == record.id)) return;

        records.add(record);
        await _writeAll(records);
      });

  @override
  Future<List<GameRecord>> fetchAll() => _serialized(_readAll);

  @override
  Future<List<GameRecord>> fetchForKeeper(String keeperName) async {
    final records = await fetchAll();
    return [
      for (final record in records)
        if (record.belongsTo(keeperName)) record,
    ];
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<SharedPreferences?> _deviceStorage() async {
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

  Future<List<GameRecord>> _readAll() async {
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

      // Catatan yang rusak dilewati tanpa membuang catatan lain
      final records = <GameRecord>[];
      for (final entry in decoded) {
        try {
          records.add(GameRecord.fromJson(entry as Map<String, dynamic>));
        } catch (error) {
          debugPrint('Catatan permainan tidak valid dan diabaikan: $error');
        }
      }
      return records;
    } catch (error) {
      debugPrint('Riwayat permainan tidak valid dan diabaikan: $error');
      return [];
    }
  }

  Future<void> _writeAll(List<GameRecord> records) async {
    final raw = jsonEncode([for (final record in records) record.toJson()]);
    _memoryCache = raw;

    final preferences = await _deviceStorage();
    if (preferences == null) return;
    try {
      final saved = await preferences.setString(_storageKey, raw);
      if (!saved) debugPrint('Riwayat permainan tidak tersimpan pada perangkat.');
    } catch (error) {
      _deviceStorageAvailable = false;
      debugPrint('Riwayat permainan gagal disimpan: $error');
    }
  }
}