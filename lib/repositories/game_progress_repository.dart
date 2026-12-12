import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Sumber data progres permainan yang belum selesai, satu per akun Keeper
// Data berupa teks JSON hasil GameState.toJson()
// Implementasi lokal dipakai saat ini. Integrasi backend cukup membuat kelas
// baru yang memenuhi kontrak ini lalu memasangnya pada GameProgressStore.repository
abstract interface class GameProgressRepository {
  // false bila data hanya bertahan selama aplikasi terbuka
  bool get isPersistent;

  // null bila akun belum memiliki progres
  Future<String?> read(String accountId);

  Future<void> write(String accountId, String data);

  Future<void> delete(String accountId);
}

// Penyimpanan lokal pada perangkat
// Salinan di memori dipakai bila penyimpanan perangkat tidak tersedia
class LocalGameProgressRepository implements GameProgressRepository {
  LocalGameProgressRepository();

  static const String _keyPrefix = 'technotopia.progress.';

  final Map<String, String> _memoryCache = {};
  SharedPreferences? _preferences;
  bool _deviceStorageAvailable = true;

  // Bernilai false bila penyimpanan perangkat (plugin) gagal digunakan
  @override
  bool get isPersistent => _deviceStorageAvailable;

  @override
  Future<String?> read(String accountId) async {
    final key = '$_keyPrefix$accountId';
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
      await delete(accountId);
      return null;
    }
  }

  @override
  Future<void> write(String accountId, String data) async {
    final key = '$_keyPrefix$accountId';
    _memoryCache[key] = data;

    final preferences = await _deviceStorage();
    if (preferences == null) return;
    try {
      final saved = await preferences.setString(key, data);
      if (!saved) debugPrint('Progres Keeper tidak tersimpan pada perangkat.');
    } catch (error, stackTrace) {
      _markDeviceStorageUnavailable(error, stackTrace);
    }
  }

  @override
  Future<void> delete(String accountId) async {
    final key = '$_keyPrefix$accountId';
    _memoryCache.remove(key);
    final preferences = await _deviceStorage();
    if (preferences == null) return;
    try {
      await preferences.remove(key);
    } catch (error, stackTrace) {
      _markDeviceStorageUnavailable(error, stackTrace);
    }
  }

  Future<SharedPreferences?> _deviceStorage() async {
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

  void _markDeviceStorageUnavailable(Object error, StackTrace stackTrace) {
    _deviceStorageAvailable = false;
    debugPrint('Penyimpanan perangkat tidak dapat digunakan: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}