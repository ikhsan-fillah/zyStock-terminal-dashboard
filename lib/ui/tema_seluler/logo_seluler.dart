/// Logo app "Z yang naik" (K13 konsep A) untuk layar HP. Garisnya disalin dari
/// `android/app/src/main/res/drawable/ic_launcher_depan.xml`; susunan ubinnya
/// mengikuti `docs/android/logo/zystock-logo-1024-square.svg`. Vektor Android
/// tidak bisa dipakai langsung oleh Flutter, jadi digambar ulang di sini.
library;

import 'package:flutter/widgets.dart';

import 'warna_seluler.dart';

/// Ubin logo persegi: latar lavender dan huruf Z berujung panah.
class LogoSeluler extends StatelessWidget {
  /// Membuat logo bersisi [ukuran] dp. Induknya tidak boleh memaksa lebar.
  const LogoSeluler({this.ukuran = 64, super.key});

  /// Panjang sisi.
  final double ukuran;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Logo zyStock',
    child: CustomPaint(
      size: Size.square(ukuran),
      painter: const _PelukisLogo(),
    ),
  );
}

class _PelukisLogo extends CustomPainter {
  const _PelukisLogo();

  @override
  void paint(Canvas canvas, Size size) {
    // Koordinat asli aset: kanvas 108 x 108.
    canvas.scale(size.width / 108, size.height / 108);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 108, 108),
        const Radius.circular(31),
      ),
      Paint()..color = WarnaSeluler.lavender,
    );
    // Pembesaran yang sama dengan SVG logo.
    canvas
      ..translate(54, 53)
      ..scale(1.36)
      ..translate(-54, -53);
    final garis = Paint()
      ..color = WarnaSeluler.dasar
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // M28,34 H68 L30,72 H56 L80,50
    canvas.drawPath(
      Path()
        ..moveTo(28, 34)
        ..lineTo(68, 34)
        ..lineTo(30, 72)
        ..lineTo(56, 72)
        ..lineTo(80, 50),
      garis,
    );
    // M66,50 H80 V64
    canvas.drawPath(
      Path()
        ..moveTo(66, 50)
        ..lineTo(80, 50)
        ..lineTo(80, 64),
      garis,
    );
  }

  @override
  bool shouldRepaint(_PelukisLogo lama) => false;
}
