/// Hitungan menu busur (BS1, BS2). Koordinat layar: y ke bawah, titik nol di
/// pusat tombol Tanya.
library;

import 'dart:math' as math;

import 'gerak.dart';

/// Sudut butir dalam derajat: Cari saham, Minta analisa, Tanya Claude.
const List<double> sudutBusur = [208, 239, 270];

/// Jarak pusat butir dari pusat tombol.
const double jarakBusur = 150;

/// BS2: jari sedekat ini dengan pusat butir menyorotnya.
const double jarakKenaBusur = 46;

/// Letak butir ke-[i] saat gerak [x] (0 tertutup, 1 terbuka).
(double, double) posisiBusur(int i, [double x = 1]) {
  final r = sudutBusur[i] * math.pi / 180;
  return (math.cos(r) * jarakBusur * x, math.sin(r) * jarakBusur * x);
}

/// Butir terdekat dengan jari di ([dx], [dy]); null bila tidak ada yang dekat.
int? busurKena(double dx, double dy) {
  int? hasil;
  var terdekat = jarakKenaBusur;
  for (var i = 0; i < sudutBusur.length; i++) {
    final (x, y) = posisiBusur(i);
    final jarak = math.sqrt((dx - x) * (dx - x) + (dy - y) * (dy - y));
    if (jarak <= terdekat) {
      hasil = i;
      terdekat = jarak;
    }
  }
  return hasil;
}

/// Skala butir selama mekar.
double skalaButirBusur(double x) => math.max(0.01, antara(0.3, 1, x));

/// Opasitas butir selama mekar.
double opasitasButirBusur(double x) => jepit(x * 1.6, 0, 1);

/// Label baru muncul setelah butirnya hampir sampai.
double opasitasLabelBusur(double x) => jepit((x - 0.6) / 0.4, 0, 1);

/// Opasitas tirai di belakang busur.
double opasitasTiraiBusur(double x) => jepit(x, 0, 1) * 0.7;
