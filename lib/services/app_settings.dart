import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Preferensi aplikasi yang bertahan antar sesi:
// sakelar suara dan skor tertinggi pemain.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const String _soundKey = 'technotopia.soundEnabled';
  static const String _highScoreKey = 'technotopia.highScore';

  bool _soundEnabled = true;
  int _highScore = 0;
  bool _loaded = false;

  bool get soundEnabled => _soundEnabled;
  int get highScore => _highScore;
  bool get isLoaded => _loaded;

  // Memuat preferensi sekali di awal aplikasi; gagal membaca tidak mengubah default
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled = prefs.getBool(_soundKey) ?? true;
      _highScore = prefs.getInt(_highScoreKey) ?? 0;
      _loaded = true;
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Gagal memuat pengaturan: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    if (_soundEnabled == value) return;
    _soundEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_soundKey, value);
    } catch (error, stackTrace) {
      debugPrint('Gagal menyimpan sakelar suara: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // Mengembalikan true bila skor baru memecahkan rekor sebelumnya
  Future<bool> submitScore(int score) async {
    if (score <= _highScore) return false;
    _highScore = score;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_highScoreKey, score);
      return true;
    } catch (error, stackTrace) {
      debugPrint('Gagal menyimpan skor tertinggi: $error');
      debugPrintStack(stackTrace: stackTrace);
      return true;
    }
  }
}
