import 'package:flutter/material.dart';

// Sumber warna terpusat untuk seluruh aplikasi
abstract final class AppColors {
  // Warna dasar (mengikuti palet desain Technotopia)
  static const Color background = Color(0xFFFFFDD0);
  static const Color primary = Color(0xFF182B3A);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Permukaan (kartu, kolom input)
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF7F8FC);
  static const Color border = Color(0xFFE2E8F0);
  static const Color outline = Color(0xFF989898);

  // Teks
  static const Color textPrimary = primary;
  static const Color textSecondary = Color(0xFF374151);
  static const Color textHint = Color(0xFF64748B);

  // Status
  static const Color error = Color(0xFFEF5350);

  // Aksen untuk informasi ekonomi dan aksi pada layar permainan
  static const Color coin = Color(0xFFF9C23C);
  static const Color reputation = Color(0xFFFFCD29);
  static const Color accentOrange = Color(0xFFD3883E);
  static const Color capacityBlue = Color(0xFF1E88E5);
  static const Color success = Color(0xFF3C9B75);
  static const Color mutedSurface = Color(0xFFF7F8FC);

  // Warna untuk selisih nilai, yaitu naik, turun, atau tetap
  static Color forDelta(int delta, {Color neutral = primary}) {
    if (delta > 0) return success;
    if (delta < 0) return error;
    return neutral;
  }
}
