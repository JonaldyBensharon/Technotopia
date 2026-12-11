import 'package:flutter/material.dart';

// Sumber warna terpusat untuk seluruh aplikasi
abstract final class AppColors {
  // Warna dasar
  static const Color background = Color(0xFFFFE5B4);
  static const Color primary = Color(0xFF192A3A);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Permukaan (kartu, kolom input)
  static const Color surface = Color(0xFFFFF8EA);
  static const Color inputFill = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE8E4DB);
  static const Color outline = Color(0xFFB9B2A5);

  // Teks
  static const Color textPrimary = primary;
  static const Color textSecondary = Color(0xFF4A5866);
  static const Color textHint = Color(0xFF8A939C);

  // Status
  static const Color error = Color(0xFFEF5350);

  // Aksen untuk informasi ekonomi dan aksi pada layar permainan
  static const Color coin = Color(0xFFF2B544);
  static const Color reputation = Color(0xFFF4C95D);
  static const Color accentOrange = Color(0xFFF7A36B);
  static const Color accentOrangeDark = Color(0xFFD97835);
  static const Color capacityBlue = Color(0xFF438FD8);
  static const Color success = Color(0xFF3C9B75);
  static const Color mutedSurface = Color(0xFFFFF1D8);
}
