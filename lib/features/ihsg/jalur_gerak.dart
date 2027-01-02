/// Jalur harga hari ini di baris Saham bergerak (LS11). Warna diberikan
/// pemakai, jadi dipakai dua app.
library;

import 'package:flutter/rendering.dart';

import '../../core/pemindai/saham_bergerak.dart';
import '../../data/models/harga_siang.dart';

/// Garis tutup kemarin dan harga hari ini; terputus saat istirahat.
class PelukisJalurGerak extends CustomPainter {
  const PelukisJalurGerak(
    this.potret,
    this.saham, {
    required this.warnaDasar,
    required this.warnaGaris,
  });

  final List<PotretSiang> potret;
  final SahamGerak saham;
  final Color warnaDasar;
  final Color warnaGaris;

  /// Menit WIB sejak 00.00.
  static int _menit(DateTime t) {
    final w = t.toUtc().add(const Duration(hours: 7));
    return w.hour * 60 + w.minute;
  }

  /// Sumbu datar 09.00 sampai 16.15 WIB.
  static const int _awal = 9 * 60;
  static const int _akhir = 16 * 60 + 15;

  @override
  void paint(Canvas canvas, Size size) {
    final dasar = saham.tutupKemarin;
    var bawah = dasar;
    var atas = dasar;
    for (final p in potret) {
      if (p.harga < bawah) bawah = p.harga;
      if (p.harga > atas) atas = p.harga;
    }
    final rentang = atas - bawah == 0 ? 1 : atas - bawah;
    double y(double h) => size.height - 1 - (h - bawah) / rentang * (size.height - 2);
    double x(DateTime t) =>
        ((_menit(t) - _awal) / (_akhir - _awal)).clamp(0.0, 1.0) * size.width;

    final garis = Paint()
      ..color = warnaDasar
      ..strokeWidth = 1;
    for (var i = 0.0; i < size.width; i += 5) {
      canvas.drawLine(Offset(i, y(dasar)), Offset(i + 2, y(dasar)), garis);
    }

    final jalur = Path();
    DateTime? sebelum;
    for (final p in potret) {
      final titik = Offset(x(p.waktuHarga), y(p.harga));
      if (sebelum == null ||
          p.waktuHarga.difference(sebelum).inMinutes > 30) {
        jalur.moveTo(titik.dx, titik.dy);
        jalur.lineTo(titik.dx + 1, titik.dy);
      } else {
        jalur.lineTo(titik.dx, titik.dy);
      }
      sebelum = p.waktuHarga;
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = warnaGaris,
    );
  }

  @override
  bool shouldRepaint(PelukisJalurGerak lama) =>
      lama.potret != potret ||
      lama.saham != saham ||
      lama.warnaGaris != warnaGaris;
}
