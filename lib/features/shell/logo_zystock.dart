import 'package:flutter/material.dart';

import '../../ui/tema/zy_colors.dart';

/// Logo zyStock konsep K13 "Z yang naik" (PUTUSAN Ikhsan 6 Des 2026), digambar
/// dari jalur yang sama dengan `zystock-logo-1024-square.svg` supaya tidak perlu
/// berkas gambar. Hiasan saja, tidak dibaca pembaca layar.
class LogoZyStock extends StatelessWidget {
  /// Membuat logo bersisi [ukuran] piksel logis.
  const LogoZyStock({this.ukuran = 22, super.key});

  /// Panjang sisi logo.
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(ukuran),
        painter: const _PelukisLogo(),
      ),
    );
  }
}

class _PelukisLogo extends CustomPainter {
  const _PelukisLogo();

  @override
  void paint(Canvas canvas, Size size) {
    // Ruang gambar SVG asli: 108 x 108.
    canvas.scale(size.width / 108);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 108, 108),
        const Radius.circular(22),
      ),
      Paint()..color = ZyColors.logoLatar,
    );
    // Sama dengan transform SVG: translate(54 53) scale(1.36) translate(-54 -53).
    canvas
      ..translate(54, 53)
      ..scale(1.36)
      ..translate(-54, -53);
    final pena = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ZyColors.logoGaris;
    canvas
      ..drawPath(
        Path()
          ..moveTo(28, 34)
          ..lineTo(68, 34)
          ..lineTo(30, 72)
          ..lineTo(56, 72)
          ..lineTo(80, 50),
        pena,
      )
      ..drawPath(
        Path()
          ..moveTo(66, 50)
          ..lineTo(80, 50)
          ..lineTo(80, 64),
        pena,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
