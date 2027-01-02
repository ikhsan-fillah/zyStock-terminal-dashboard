/// Judul Detail yang menyusut mengikuti gulir (JS1, JS2). Murni Dart, terikat
/// posisi gulir, bukan waktu.
library;

import 'gerak.dart';

/// Jarak gulir sampai judul selesai menyusut.
const double jarakSusut = 150;

/// Posisi judul besar terhadap pojok kiri atas area konten.
const double judulAwalX = 14, judulAwalY = 98;

/// Posisi judul kecil di kepala.
const double judulAkhirX = 74, judulAkhirY = 24;

/// Skala judul kecil.
const double judulSkalaAkhir = 0.28;

/// Keadaan judul pada satu posisi gulir.
typedef KeadaanJudul = ({
  double t,
  double x,
  double y,
  double skala,
  double opasitasKepala,
});

/// Keadaan judul pada [gulir]. Versi [diam] berganti sekali di `t > 0,55`
/// tanpa posisi antara (GD6). [y0] = posisi awal menurut tata letak.
KeadaanJudul judulMenyusut(
  double gulir, {
  bool diam = false,
  double y0 = judulAwalY,
}) {
  var t = jepit(gulir / jarakSusut, 0, 1);
  if (diam) t = t > 0.55 ? 1 : 0;
  return (
    t: t,
    x: antara(judulAwalX, judulAkhirX, t),
    y: antara(y0, judulAkhirY, t),
    skala: antara(1, judulSkalaAkhir, t),
    opasitasKepala: jepit((t - 0.6) / 0.4, 0, 1),
  );
}
