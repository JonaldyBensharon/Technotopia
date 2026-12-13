import 'package:flutter/widgets.dart' show StringCharacters;

import 'keeper.dart';

// Identitas akun Keeper yang sedang masuk
// id tidak berubah dan menjadi kunci seluruh data permainan milik akun
// (pada Firebase: uid), email menjadi identitas masuk, sedangkan name adalah
// Nama Keeper yang ditampilkan dan tidak harus unik
class KeeperAccount {
  const KeeperAccount({
    required this.id,
    required this.email,
    required this.name,
  });

  final String id;
  final String email;
  final String name;
}

// Aturan Email, Kata Sandi, dan Nama Keeper yang dipakai bersama oleh seluruh input akun
// Mengembalikan null bila valid
abstract final class KeeperCredentialRules {
  static const int minNameLength = 3;
  static const int minPasswordLength = 6;
  static const int maxLength = 20;

  // Batas panjang alamat email menurut standar (RFC 5321)
  static const int maxEmailLength = 254;
  static const int _maxEmailLocalLength = 64;

  // Satu "@", bagian domain memuat minimal satu titik, tanpa spasi
  static final RegExp _emailPattern = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+"
    r'@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?'
    r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$',
  );

  // Email diperiksa setelah spasi tepi dibuang
  static String? emailError(String email) {
    final value = email.trim();
    if (value.isEmpty) return 'Email wajib diisi.';
    if (value.length > maxEmailLength) {
      return 'Email maksimal $maxEmailLength karakter.';
    }

    final at = value.indexOf('@');
    final local = at < 0 ? '' : value.substring(0, at);
    final valid = _emailPattern.hasMatch(value) &&
        local.length <= _maxEmailLocalLength &&
        !local.startsWith('.') &&
        !local.endsWith('.') &&
        !value.contains('..');
    return valid ? null : 'Format email tidak valid.';
  }

  // Nama diperiksa setelah spasi tepi dibuang
  // Nama tidak perlu unik, tetapi tidak boleh sama dengan Keeper NPC
  static String? nameError(String name) {
    final trimmed = name.trim();
    return _lengthError('Nama Keeper', trimmed, minNameLength) ??
        (KeeperType.isNpcName(trimmed)
            ? 'Nama ini tidak dapat digunakan.'
            : null);
  }

  static String? passwordError(String password) =>
      _lengthError('Kata sandi', password, minPasswordLength);

  static String? _lengthError(String label, String value, int minLength) {
    final length = value.characters.length;
    if (length < minLength) return '$label minimal $minLength karakter.';
    if (length > maxLength) return '$label maksimal $maxLength karakter.';
    return null;
  }
}