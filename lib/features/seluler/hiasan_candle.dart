/// Hiasan candle di layar masuk, disalin dari koordinat kanvas (346 x 170).
/// Ini gambar hias, BUKAN data pasar.
library;

import 'package:flutter/widgets.dart';

import '../../ui/tema_seluler/warna_seluler.dart';

/// Satu candle hias: titik tengah, ujung sumbu, badan, dan apakah berongga.
const List<(double, double, double, double, double, bool)> _candle = [
  (8.0, 159.9, 170.0, 163.3, 5.2, false),
  (23.7, 152.7, 166.2, 158.9, 5.9, false),
  (39.4, 141.5, 160.6, 144.3, 9.4, false),
  (55.1, 136.9, 144.4, 139.5, 3.6, false),
  (70.9, 130.2, 150.6, 135.9, 11.4, false),
  (86.6, 122.3, 152.0, 134.5, 4.9, true),
  (102.3, 132.3, 146.6, 135.5, 9.1, false),
  (118.0, 109.4, 140.0, 112.8, 22.8, false),
  (133.7, 96.8, 115.8, 99.4, 12.0, false),
  (149.4, 74.1, 99.4, 77.8, 13.6, false),
  (165.1, 61.7, 83.0, 66.6, 14.0, false),
  (180.9, 49.4, 68.8, 53.6, 13.6, false),
  (196.6, 36.9, 59.1, 43.3, 12.4, false),
  (212.3, 32.2, 59.3, 38.6, 18.1, true),
  (228.0, 28.6, 56.0, 38.5, 17.2, false),
  (243.7, 10.5, 34.5, 23.9, 8.5, false),
  (259.4, 4.0, 27.7, 9.5, 14.9, false),
  (275.1, 0.0, 29.7, 10.8, 12.4, true),
  (290.9, 14.8, 49.2, 22.1, 16.5, true),
  (306.6, 37.1, 52.3, 38.9, 3.7, true),
  (322.3, 36.7, 45.0, 41.7, 2.0, true),
  (338.0, 23.7, 51.5, 30.2, 17.8, false),
];

/// Hiasan selebar induk, tinggi mengikuti perbandingan 346 : 170.
class HiasanCandle extends StatelessWidget {
  /// Membuat hiasan.
  const HiasanCandle({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 346 / 170,
      child: CustomPaint(painter: _Pelukis()),
    ),
  );
}

class _Pelukis extends CustomPainter {
  const _Pelukis();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 346);
    final isi = Paint()..color = WarnaSeluler.dasar;
    final garis = Paint()
      ..color = WarnaSeluler.dasar
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const sudut = Radius.circular(2);
    for (final (x, atas, bawah, y, tinggi, rongga) in _candle) {
      canvas.drawLine(Offset(x, atas), Offset(x, bawah), garis);
      final lebar = rongga ? 8.0 : 10.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - lebar / 2, y, lebar, tinggi),
          sudut,
        ),
        rongga ? garis : isi,
      );
    }
  }

  @override
  bool shouldRepaint(_Pelukis lama) => false;
}
