/// Aturan strip "Hari ini" tab IHSG (N8, revisi 4f putaran kedua). Murni Dart.
library;

import '../format/perubahan.dart';

/// Tren IHSG. Kata selalu ditulis, warna bukan satu-satunya penanda.
enum TrenIhsg {
  /// Tutup di atas MA20 dan MA20 di atas MA50.
  naik('NAIK', '▲'),

  /// Tutup di bawah MA20 dan MA20 di bawah MA50.
  turun('TURUN', '▼'),

  /// Selain itu.
  campuran('CAMPURAN', '◆');

  const TrenIhsg(this.label, this.simbol);

  /// Kata tampilan.
  final String label;

  /// Simbol arah.
  final String simbol;
}

/// Tren dari [tutup], [ma20], dan [ma50]. Salah satu null: null (tidak
/// ditebak). NAIK bila tutup > MA20 dan MA20 > MA50; TURUN bila sebaliknya
/// (tutup < MA20 dan MA20 < MA50); selain itu CAMPURAN.
TrenIhsg? trenIhsg({double? tutup, double? ma20, double? ma50}) {
  if (tutup == null || ma20 == null || ma50 == null) return null;
  if (tutup > ma20 && ma20 > ma50) return TrenIhsg.naik;
  if (tutup < ma20 && ma20 < ma50) return TrenIhsg.turun;
  return TrenIhsg.campuran;
}

/// Zona Stoch RSI %K untuk label strip dan panel.
enum ZonaStoch {
  /// %K di atas 80.
  jenuhBeli('jenuh beli'),

  /// %K 20 sampai 80.
  netral('netral'),

  /// %K di bawah 20.
  jenuhJual('jenuh jual');

  const ZonaStoch(this.kata);

  /// Kata tampilan.
  final String kata;
}

/// Zona dari %K; null bila [k] null.
ZonaStoch? zonaStoch(double? k) {
  if (k == null) return null;
  if (k > 80) return ZonaStoch.jenuhBeli;
  if (k < 20) return ZonaStoch.jenuhJual;
  return ZonaStoch.netral;
}

/// Jumlah saham naik, turun, dan tetap. [terisi] = saham yang punya ubah
/// harian; yang null tidak ikut dihitung dan tidak dianggap tetap.
class HitunganArah {
  /// Membuat hitungan.
  const HitunganArah({
    required this.naik,
    required this.turun,
    required this.tetap,
    required this.total,
  });

  /// Ubah tampil (2 digit) di atas nol.
  final int naik;

  /// Ubah tampil di bawah nol.
  final int turun;

  /// Ubah tampil tepat nol.
  final int tetap;

  /// Jumlah saham yang dihitung ("dari N").
  final int total;

  /// Terisi sebagian: [terisi] kurang dari [total] yang diminta.
  int get terisi => naik + turun + tetap;
}

/// Menghitung arah dari [ubahPersen] per saham (null = belum ada data, tidak
/// dihitung). Arah mengikuti angka yang tampil (2 digit), jadi -0,004 jadi
/// tetap. [total] di hasil adalah jumlah saham dalam daftar.
HitunganArah hitungArahSaham(Iterable<double?> ubahPersen) {
  var naik = 0, turun = 0, tetap = 0, total = 0;
  for (final u in ubahPersen) {
    total++;
    final t = bulatkanUntukTampil(u, 2);
    if (t == null) continue;
    if (t > 0) {
      naik++;
    } else if (t < 0) {
      turun++;
    } else {
      tetap++;
    }
  }
  return HitunganArah(naik: naik, turun: turun, tetap: tetap, total: total);
}
