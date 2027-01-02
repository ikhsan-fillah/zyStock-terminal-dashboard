/// G15 (GB1): rumus baris yang ditarik ke kiri.
library;

import 'gerak.dart';

/// Posisi baris untuk tarikan [dx]: ke kiri mengikuti jari, ke kanan hanya
/// karet 30 px.
double posisiGeser(double dx) => dx > 0 ? karet(dx, 30) : dx;

/// Apakah tarikan jadi: lewat 42% [lebar], atau jentikan ke kiri lebih dari
/// 900 px per detik.
bool geserJadi(double x, double lebar, double kecepatan) =>
    -x > 0.42 * lebar || (x < 0 && kecepatan < -900);

/// Skala dan opasitas ikon dan label di belakang baris.
({double skala, double opasitas}) tampilanGeser(double x) {
  final t = jepit(-x / 110, 0, 1);
  return (skala: antara(0.7, 1, t), opasitas: t);
}
