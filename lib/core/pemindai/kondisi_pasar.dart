/// Kondisi pasar tab IHSG (N10). Tanpa Flutter.
///
/// Dihitung dari saham yang angka hariannya terisi, BUKAN seluruh BEI.
/// Nilai null tidak dihitung ke kelompok mana pun (aturan d).
library;

import 'pemindai.dart';

/// Ambang Stoch RSI kondisi pasar (revisi 4f: di atas 80, di bawah 20).
const double ambangJenuhBeli = 80;

/// Ambang jenuh jual.
const double ambangJenuhJual = 20;

/// Ringkasan kondisi pasar dari daftar [BarisPemindai].
class KondisiPasar {
  /// Membuat ringkasan.
  const KondisiPasar({
    required this.total,
    required this.naik,
    required this.tetap,
    required this.turun,
    required this.terisiUbah,
    required this.diAtasMa20,
    required this.terisiMa20,
    required this.diAtasMa50,
    required this.terisiMa50,
    required this.stochAtas,
    required this.stochBawah,
    required this.terisiStoch,
    required this.naikTerbesar,
    required this.turunTerbesar,
  });

  /// Jumlah saham pada daftar.
  final int total;

  /// Jumlah naik, tetap, turun (hanya yang ubahnya terisi).
  final int naik, tetap, turun;

  /// Jumlah saham dengan ubah harian terisi.
  final int terisiUbah;

  /// Jumlah di atas MA20 dan jumlah yang MA20-nya terisi.
  final int diAtasMa20, terisiMa20;

  /// Jumlah di atas MA50 dan jumlah yang MA50-nya terisi.
  final int diAtasMa50, terisiMa50;

  /// Jumlah Stoch %K di atas 80 dan di bawah 20.
  final int stochAtas, stochBawah;

  /// Jumlah saham dengan Stoch %K terisi.
  final int terisiStoch;

  /// Tiga kenaikan terbesar (ubah menurun), hanya yang ubahnya > 0.
  final List<BarisPemindai> naikTerbesar;

  /// Tiga penurunan terbesar (ubah menaik), hanya yang ubahnya < 0.
  final List<BarisPemindai> turunTerbesar;
}

/// Menghitung [KondisiPasar] dari [daftar].
KondisiPasar hitungKondisiPasar(List<BarisPemindai> daftar) {
  var naik = 0, tetap = 0, turun = 0, ub = 0;
  var a20 = 0, t20 = 0, a50 = 0, t50 = 0, sa = 0, sb = 0, ts = 0;
  for (final b in daftar) {
    final u = b.ubahPct;
    if (u != null && u.isFinite) {
      ub++;
      if (u > 0) {
        naik++;
      } else if (u < 0) {
        turun++;
      } else {
        tetap++;
      }
    }
    final m20 = b.vsMa20Pct;
    if (m20 != null && m20.isFinite) {
      t20++;
      if (m20 > 0) a20++;
    }
    final m50 = b.vsMa50Pct;
    if (m50 != null && m50.isFinite) {
      t50++;
      if (m50 > 0) a50++;
    }
    final k = b.stochK;
    if (k != null && k.isFinite) {
      ts++;
      if (k > ambangJenuhBeli) sa++;
      if (k < ambangJenuhJual) sb++;
    }
  }
  final denganUbah = [
    for (final b in daftar)
      if (b.ubahPct != null && b.ubahPct!.isFinite) b,
  ];
  final naikUrut = [
    for (final b in denganUbah)
      if (b.ubahPct! > 0) b,
  ]..sort(_banding((x) => -x.ubahPct!));
  final turunUrut = [
    for (final b in denganUbah)
      if (b.ubahPct! < 0) b,
  ]..sort(_banding((x) => x.ubahPct!));
  return KondisiPasar(
    total: daftar.length,
    naik: naik,
    tetap: tetap,
    turun: turun,
    terisiUbah: ub,
    diAtasMa20: a20,
    terisiMa20: t20,
    diAtasMa50: a50,
    terisiMa50: t50,
    stochAtas: sa,
    stochBawah: sb,
    terisiStoch: ts,
    naikTerbesar: naikUrut.take(3).toList(),
    turunTerbesar: turunUrut.take(3).toList(),
  );
}

// Urut stabil: kunci dulu, kode sebagai pemutus seri.
int Function(BarisPemindai, BarisPemindai) _banding(
  double Function(BarisPemindai) kunci,
) => (a, b) {
  final c = kunci(a).compareTo(kunci(b));
  return c != 0 ? c : a.kode.compareTo(b.kode);
};
