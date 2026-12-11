import 'package:flutter/widgets.dart';

// Utilitas untuk menyesuaikan ukuran komponen dengan ukuran layar
class Responsive {
  Responsive._(this.screenSize, this.scale);

  factory Responsive.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final widthScale = size.width / _baseWidth;
    final heightScale = size.height / _baseHeight;

    // menggunakan sisi yang paling membatasi agar tampilan tidak terlalu besar
    // pada layar landscape, seperti  monitor
    final scale = (widthScale < heightScale ? widthScale : heightScale)
        .clamp(_minScale, _maxScale)
        .toDouble();

    return Responsive._(size, scale);
  }

  static const double _baseWidth = 375;
  static const double _baseHeight = 812;
  static const double _minScale = 0.85;
  static const double _maxScale = 1.6;

  /// Lebar maksimum konten pada ukuran acuan, sebelum dikalikan scale
  static const double _baseMaxContentWidth = 420;

  final Size screenSize;
  final double scale;

  /// Ukuran komponen jarak, padding, radius, ikon, tinggi tombol
  double dp(double value) => value * scale;

  /// Ukuran teks
  double sp(double value) => value * scale;

  /// Lebar maksimum area konten agar tidak terlalu melebar pada layar lebar
  double get maxContentWidth => dp(_baseMaxContentWidth);
}