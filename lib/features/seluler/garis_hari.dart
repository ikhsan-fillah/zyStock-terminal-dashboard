/// Garis harga hari ini dari potret (MD8, MD9): sumbu x menit sejak 09.00
/// WIB, putus saat istirahat, garis titik-titik = penutupan sebelumnya.
library;

import 'package:flutter/material.dart';

import '../../data/models/harga_siang.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Menit sesi 09.00 sampai 16.15 WIB.
const int menitSesiHari = 7 * 60 + 15;

/// Jeda lebih dari ini diputus (istirahat).
const Duration jedaPutusGaris = Duration(minutes: 30);

/// Posisi mendatar 0..1 dari waktu harga.
double posisiSesi(DateTime waktu) {
  final w = waktu.toUtc().add(const Duration(hours: 7));
  return ((w.hour * 60 + w.minute - 9 * 60) / menitSesiHari).clamp(0.0, 1.0);
}

/// Melukis garis hari ini. Tanpa potret tidak melukis apa pun (MD9).
class PelukisHariIni extends CustomPainter {
  /// Membuat pelukis.
  const PelukisHariIni(this.potret, {required this.dasar, required this.warna});

  /// Potret hari ini, terlama dulu.
  final List<PotretSiang> potret;

  /// Penutupan sebelumnya.
  final double? dasar;

  /// Warna garis.
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    if (potret.isEmpty) return;
    final nilai = [for (final p in potret) p.harga, ?dasar];
    var bawah = nilai.reduce((a, b) => a < b ? a : b);
    var atas = nilai.reduce((a, b) => a > b ? a : b);
    if (atas == bawah) {
      atas += 1;
      bawah -= 1;
    }
    const tepi = 1.5;
    double y(double v) =>
        tepi + (atas - v) / (atas - bawah) * (size.height - 2 * tepi);
    double x(DateTime t) => posisiSesi(t) * size.width;

    if (dasar case final d?) {
      final cat = Paint()
        ..color = WarnaSeluler.teks3
        ..strokeWidth = 1;
      for (var i = 0.0; i < size.width; i += 5) {
        canvas.drawLine(Offset(i, y(d)), Offset(i + 2, y(d)), cat);
      }
    }
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final garis = Path();
    PotretSiang? lalu;
    for (final p in potret) {
      final titik = Offset(x(p.waktuHarga), y(p.harga));
      if (lalu == null ||
          p.waktuHarga.difference(lalu.waktuHarga) > jedaPutusGaris) {
        garis.moveTo(titik.dx, titik.dy);
        // Titik tunggal tetap terlihat.
        garis.lineTo(titik.dx + 0.5, titik.dy);
      } else {
        garis.lineTo(titik.dx, titik.dy);
      }
      lalu = p;
    }
    canvas.drawPath(garis, cat);
  }

  @override
  bool shouldRepaint(PelukisHariIni lama) =>
      lama.potret != potret || lama.dasar != dasar || lama.warna != warna;
}
