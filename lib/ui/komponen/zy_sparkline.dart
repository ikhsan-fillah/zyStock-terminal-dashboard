import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';

/// Grafik mini (garis) untuk deret harga pendek. Warna garis mengikuti arah
/// (hijau naik, merah turun, abu datar), tetapi arah selalu juga ditulis di
/// sebelahnya sebagai ▲ ▼ ◆ dan tanda; warna bukan satu-satunya penanda.
///
/// Deret kurang dari 2 titik tidak menggambar apa pun (pemanggil menulis "-").
class ZySparkline extends StatelessWidget {
  /// Membuat grafik mini. [semanticLabel] menjelaskan isinya untuk pembaca
  /// layar.
  const ZySparkline({
    required this.nilai,
    required this.semanticLabel,
    this.lebar = 56,
    this.tinggi = 16,
    super.key,
  });

  /// Deret nilai, terlama dulu.
  final List<double> nilai;

  /// Deskripsi untuk Semantics.
  final String semanticLabel;

  /// Lebar gambar.
  final double lebar;

  /// Tinggi gambar.
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: SizedBox(
        width: lebar,
        height: tinggi,
        child: CustomPaint(painter: _PelukisSparkline(nilai)),
      ),
    );
  }
}

class _PelukisSparkline extends CustomPainter {
  const _PelukisSparkline(this.nilai);

  final List<double> nilai;

  @override
  void paint(Canvas canvas, Size size) {
    if (nilai.length < 2) return;
    var rendah = nilai.first;
    var tinggi = nilai.first;
    for (final v in nilai) {
      if (v < rendah) rendah = v;
      if (v > tinggi) tinggi = v;
    }
    final rentang = tinggi - rendah;
    final warna = nilai.last > nilai.first
        ? ZyColors.up
        : (nilai.last < nilai.first ? ZyColors.down : ZyColors.dim);

    final jalur = Path();
    for (var i = 0; i < nilai.length; i++) {
      final x = size.width * i / (nilai.length - 1);
      // Deret datar digambar di tengah.
      final y = rentang == 0
          ? size.height / 2
          : size.height - (nilai[i] - rendah) / rentang * (size.height - 2) - 1;
      i == 0 ? jalur.moveTo(x, y) : jalur.lineTo(x, y);
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PelukisSparkline lama) => !_sama(lama.nilai, nilai);

  static bool _sama(List<double> a, List<double> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
