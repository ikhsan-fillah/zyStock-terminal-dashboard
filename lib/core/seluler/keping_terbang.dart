/// G14 (TG2): bentuk keping permintaan yang terbang dari tombol ke tab
/// Analisa. Rumus dan nilai acuan: `contoh/gerak.json`, `terbang`.
library;

import 'dart:math' as math;

import 'gerak.dart';

/// Kotak di layar: sudut kiri atas, lebar, dan tinggi.
typedef KotakKeping = ({double x, double y, double w, double h});

/// Keping pada satu saat: pusat, ukuran, dan apakah kodenya masih ditulis.
typedef Keping = ({double x, double y, double lebar, double tinggi, bool teks});

/// Keping dari [tombol] ke [tab] pada kemajuan [t] (0 sampai 1): melipat jadi
/// 92 x 44 selama `t/0,34`, melengkung dengan titik kendali 35% mendatar dan
/// 130 di atas titik tertinggi, lalu mengecil ke 22 di 28% terakhir.
Keping kepingTerbang(KotakKeping tombol, KotakKeping tab, double t) {
  final lipat = jepit(t / 0.34, 0, 1);
  final e = jepit((t - 0.2) / 0.8, 0, 1);
  final kecil = jepit((t - 0.72) / 0.28, 0, 1);
  final x0 = tombol.x + tombol.w / 2, y0 = tombol.y + tombol.h / 2;
  final sx = tab.x + tab.w / 2, sy = tab.y + tab.h / 2;
  final cx = antara(x0, sx, 0.35), cy = math.min(y0, sy) - 130;
  double bezier(double a, double c, double b) =>
      (1 - e) * (1 - e) * a + 2 * (1 - e) * e * c + e * e * b;
  return (
    x: bezier(x0, cx, sx),
    y: bezier(y0, cy, sy),
    lebar: antara(antara(tombol.w, 92, lipat), 22, kecil),
    tinggi: antara(antara(tombol.h, 44, lipat), 22, kecil),
    teks: t <= 0.74,
  );
}
