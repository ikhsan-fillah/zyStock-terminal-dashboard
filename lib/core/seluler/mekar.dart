/// Rumus kartu yang mekar jadi halaman Detail dan mundurnya (KM3 sampai KM5).
/// Murni Dart.
library;

import 'gerak.dart';

/// Kotak kartu asal, dalam koordinat layar.
typedef Kotak = ({double x, double y, double w, double h});

/// Keadaan gambar pada satu saat.
typedef GambarMekar = ({
  double kiri,
  double atas,
  double kanan,
  double bawah,
  double radius,
  double skalaDetail,
  double opasitasHantu,
  double opasitasIsi,
  double skalaBelakang,
  double radiusBelakang,
  double redup,
});

/// KM3. [q] = 0 masih kartu, 1 penuh; [dx] = geser mundur; [lebar] x [tinggi]
/// ukuran layar; [asal] kotak kartu asal.
GambarMekar gambarMekar({
  required double q,
  required double dx,
  required Kotak asal,
  required double lebar,
  required double tinggi,
}) {
  final maju = jepit(q, 0, 1);
  final geser = dx > 0 ? dx : 0.0;
  final sisa = 1 - maju;
  final g = maju * (1 - jepit(geser / lebar, 0, 1));
  return (
    kiri: asal.x * sisa,
    atas: asal.y * sisa,
    kanan: (lebar - asal.x - asal.w) * sisa,
    bawah: (tinggi - asal.y - asal.h) * sisa,
    radius: antara(24, geser > 0 ? 36 : 0, maju),
    skalaDetail: 1 - 0.07 * geser / lebar,
    opasitasHantu: jepit(1 - maju / 0.4, 0, 1),
    opasitasIsi: jepit((maju - 0.08) / 0.35, 0, 1),
    skalaBelakang: 1 - 0.075 * g,
    radiusBelakang: g > 0 ? 34 * jepit(g * 4, 0, 1) : 0,
    redup: 0.6 * g,
  );
}

/// KM4: tujuan mundur bila kartu asal sudah tidak ada atau di luar layar.
Kotak kotakCadangan(double lebar, double tinggi) =>
    (x: 195 * lebar / 390, y: 784 * tinggi / 844, w: 1, h: 1);

/// KM5: mundur jadi bila jaraknya lebih dari 33% lebar atau kecepatannya
/// lebih dari 700 px per detik.
bool mundurJadi({
  required double jarak,
  required double kecepatan,
  required double lebar,
}) => lewatAmbang(
  jarak: jarak,
  ambangJarak: 0.33 * lebar,
  kecepatan: kecepatan,
  ambangKecepatan: 700,
);
