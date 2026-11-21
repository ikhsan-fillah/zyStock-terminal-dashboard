/// Ringkasan hasil analisa swing untuk donat dan keterangan jumlahnya.
/// Murni Dart.
library;

import 'istilah_swing.dart';

/// Ambang "jumlah terlalu kecil" untuk donat hasil. **USULAN** (belum
/// disetujui Ikhsan): di bawah 30 analisa selesai, persentase hasil belum
/// bisa dipercaya. Disamakan dengan `ambangSampelKecil` rekam jejak ML.
const int ambangNKecilSwing = 30;

/// Cacah hasil analisa. Hanya analisa SELESAI yang masuk donat; yang masih
/// berjalan disebut terpisah.
class RingkasanHasil {
  /// Membuat ringkasan dari cacah mentah.
  const RingkasanHasil({
    this.tp1 = 0,
    this.tp2 = 0,
    this.sideways = 0,
    this.cutLoss = 0,
    this.berjalan = 0,
  });

  /// TP1 tercapai.
  final int tp1;

  /// TP2 tercapai.
  final int tp2;

  /// Sideways.
  final int sideways;

  /// Cut loss.
  final int cutLoss;

  /// Masih berjalan (tidak dihitung di donat).
  final int berjalan;

  /// Jumlah analisa selesai (n di donat).
  int get selesai => tp1 + tp2 + sideways + cutLoss;

  /// Semua analisa, selesai maupun berjalan.
  int get total => selesai + berjalan;

  /// Apakah n terlalu kecil untuk dipercaya ([ambangNKecilSwing]).
  bool get nKecil => selesai < ambangNKecilSwing;

  /// Cacah satu hasil.
  int cacah(HasilSwing h) => switch (h) {
        HasilSwing.tp1 => tp1,
        HasilSwing.tp2 => tp2,
        HasilSwing.sideways => sideways,
        HasilSwing.cutLoss => cutLoss,
        HasilSwing.berjalan => berjalan,
      };

  /// Persen (0 sampai 100) hasil [h] dari analisa selesai, atau null bila
  /// belum ada analisa selesai atau [h] adalah [HasilSwing.berjalan]. Tidak
  /// pernah 0 pengganti untuk "tidak ada data".
  double? persen(HasilSwing h) {
    if (selesai == 0 || h == HasilSwing.berjalan) return null;
    return cacah(h) * 100 / selesai;
  }
}

/// Menghitung [RingkasanHasil]. Hasil null (belum tercatat) dianggap masih
/// berjalan: tidak pernah dihitung sebagai selesai.
RingkasanHasil hitungRingkasanHasil(Iterable<HasilSwing?> hasil) {
  var tp1 = 0;
  var tp2 = 0;
  var sideways = 0;
  var cutLoss = 0;
  var berjalan = 0;
  for (final h in hasil) {
    switch (h) {
      case HasilSwing.tp1:
        tp1++;
      case HasilSwing.tp2:
        tp2++;
      case HasilSwing.sideways:
        sideways++;
      case HasilSwing.cutLoss:
        cutLoss++;
      case HasilSwing.berjalan || null:
        berjalan++;
    }
  }
  return RingkasanHasil(
    tp1: tp1,
    tp2: tp2,
    sideways: sideways,
    cutLoss: cutLoss,
    berjalan: berjalan,
  );
}
