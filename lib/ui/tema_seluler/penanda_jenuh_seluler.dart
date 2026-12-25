/// HJ1. Satu sumber ikon, warna, dan warna teks di atas blok untuk kondisi
/// jenuh bawah di HP. Katanya dari [KondisiJenuh.kata], sama dengan desktop.
library;

import 'package:flutter/material.dart';

import '../../core/pemindai/jenuh_bawah.dart';
import 'warna_seluler.dart';

/// Warna tiap kondisi.
extension TampilanJenuhSeluler on KondisiJenuh {
  /// Warna kata, ikon, dan blok.
  Color get warnaHp => switch (this) {
    KondisiJenuh.pantau => WarnaSeluler.kunyit,
    KondisiJenuh.berbalik => WarnaSeluler.berbalik,
    KondisiJenuh.batal => WarnaSeluler.batal,
  };

  /// Latar tipis.
  Color get latarHp => switch (this) {
    KondisiJenuh.pantau => WarnaSeluler.kunyitTipis,
    KondisiJenuh.berbalik => WarnaSeluler.berbalikTipis,
    KondisiJenuh.batal => WarnaSeluler.batalTipis,
  };

  /// Teks di atas blok berwarna [warnaHp].
  Color get teksDiBlok => WarnaSeluler.dasar;
}

/// Ikon kondisi: Pantau turun lalu datar di atas lantai, Berbalik kurva U di
/// atas lantai, Batal garis menembus lantai. Selalu didampingi katanya.
class IkonJenuh extends StatelessWidget {
  /// Membuat ikon.
  const IkonJenuh(this.kondisi, {this.ukuran = 18, this.warna, super.key});

  /// Pengganti warna kondisi, mis. di atas blok berwarna.
  final Color? warna;

  /// Kondisi.
  final KondisiJenuh kondisi;

  /// Sisi ikon.
  final double ukuran;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(ukuran),
    painter: _PainterIkonJenuh(kondisi, warna ?? kondisi.warnaHp),
  );
}

class _PainterIkonJenuh extends CustomPainter {
  const _PainterIkonJenuh(this.kondisi, this.warna);

  final KondisiJenuh kondisi;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final garis = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final jalur = Path();
    switch (kondisi) {
      case KondisiJenuh.pantau:
        jalur
          ..moveTo(3 * s, 5 * s)
          ..lineTo(11 * s, 14 * s)
          ..lineTo(21 * s, 14 * s);
      case KondisiJenuh.berbalik:
        jalur
          ..moveTo(5 * s, 4 * s)
          ..cubicTo(5 * s, 18 * s, 19 * s, 18 * s, 19 * s, 4 * s);
      case KondisiJenuh.batal:
        jalur
          ..moveTo(4 * s, 4 * s)
          ..lineTo(20 * s, 22 * s);
    }
    canvas.drawPath(jalur, garis);
    canvas.drawLine(Offset(3 * s, 19 * s), Offset(21 * s, 19 * s), garis);
  }

  @override
  bool shouldRepaint(_PainterIkonJenuh lama) =>
      lama.kondisi != kondisi || lama.warna != warna;
}
