// Utilitas format tampilan angka yang digunakan pada berbagai layar
abstract final class AppFormatters {
  // Memformat rasio 0 sampai 1 menjadi persentase
  static String percent(double ratio, {int maxDecimals = 1}) {
    final value = ratio * 100;
    var text = value.toStringAsFixed(maxDecimals);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    if (text == '-0') text = '0';
    return '${text.replaceAll('.', ',')}%';
  }

  // Memformat bilangan bulat dengan pemisah ribuan
  // contoh: 4000 -> "4.000"
  static String number(int value) {
    final digits = value.abs().toString();
    final result = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) result.write('.');
      result.write(digits[i]);
    }
    return result.toString();
  }

  // Memformat selisih dengan tanda
  // contoh: 120 -> "+120", -5 -> "-5", 0 -> "0"
  static String signed(int value) =>
      value > 0 ? '+${number(value)}' : number(value);

  // Memformat durasi menjadi menit:detik
  // contoh: 15 detik -> "00:15"
  static String clock(Duration duration) {
    final seconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  // Memformat durasi permainan menjadi jam:menit:detik
  static String clockHours(Duration duration) {
    final seconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$remainder';
  }

  // Memformat sisa waktu timer dengan detik dibulatkan ke atas
  // agar "00:00" hanya tampil saat waktu benar-benar habis
  // contoh: 14,2 detik -> "00:15"
  static String countdown(Duration remaining) {
    final milliseconds = remaining.inMilliseconds < 0
        ? 0
        : remaining.inMilliseconds;
    return clock(Duration(seconds: (milliseconds + 999) ~/ 1000));
  }
}
