/// Saham bergerak (LS9 sampai LS11). Murni Dart, supaya nanti dipakai juga
/// oleh notifikasi HP. Ini daftar gerak, bukan sinyal.
library;

import '../../data/models/harga_siang.dart';
import '../buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../buy_sell/teks_siang.dart' show jamWib;
import '../idx/kode_saham.dart';

/// LS9. Pilihan batas dalam persen.
const List<int> pilihanBatasGerak = [2, 3, 5, 10];

/// LS9. Batas bawaan (PUTUSAN 29 Des 2026 13.38).
const int batasGerakBawaan = 3;

/// Kelonggaran pembulatan supaya yang tepat di batas ikut dihitung.
const double _eps = 1e-9;

/// Satu saham di salah satu sisi.
class SahamGerak {
  /// Membuat baris.
  const SahamGerak({
    required this.kode,
    required this.harga,
    required this.ubah,
    required this.terjauh,
    required this.waktuHarga,
    required this.tutupKemarin,
    this.lewat,
  });

  final String kode;

  /// Harga terakhir.
  final double harga;

  /// Persen terhadap tutup kemarin, sekarang.
  final double ubah;

  /// LS11. Persen tertinggi (sisi naik) atau terendah (sisi turun) hari ini.
  final double terjauh;

  final DateTime waktuHarga;
  final double tutupKemarin;

  /// LS11. Jam potret pertama yang melewati batas; null bila tidak tertangkap.
  final String? lewat;
}

/// Satu sisi (LS10).
typedef SisiGerak = ({List<SahamGerak> sekarang, List<SahamGerak> sempat});

/// Kedua sisi. Satu saham bisa ada di keduanya.
typedef HasilGerak = ({SisiGerak naik, SisiGerak turun});

double _persen(double harga, double dasar) => (harga / dasar - 1) * 100;

/// LS9. Saham di [kode] yang punya harga hari [hariIni]; yang janggal atau
/// tanpa tutup kemarin tidak ikut.
List<HargaSiang> sahamBisaDihitung(
  Iterable<String> kode,
  Map<String, HargaSiang> harga,
  DateTime hariIni,
) => [
  for (final k in kode)
    if (k != kodeIhsgYahoo)
      if (harga[k] case final h?)
        if (!h.janggal &&
            (h.tutupKemarin ?? 0) > 0 &&
            kunciHari(h.tanggal) == kunciHari(hariIni))
          h,
];

/// LS9, LS10. [potret] hanya untuk kolom "Lewat"; tanpa itu jamnya kosong.
HasilGerak sahamBergerak({
  required Iterable<String> kode,
  required Map<String, HargaSiang> harga,
  required DateTime hariIni,
  required int batas,
  Map<String, List<PotretSiang>> potret = const {},
}) {
  final pakai = sahamBisaDihitung(kode, harga, hariIni);

  SisiGerak sisi(int arah) {
    bool lewati(double persen) => persen * arah >= batas - _eps;
    final sekarang = <SahamGerak>[];
    final sempat = <SahamGerak>[];
    for (final h in pakai) {
      final dasar = h.tutupKemarin!;
      final ubah = _persen(h.harga, dasar);
      final terjauh = _persen(arah > 0 ? h.tinggi : h.rendah, dasar);
      final kini = lewati(ubah);
      if (!kini && !lewati(terjauh)) continue;
      final pertama = (potret[h.kode] ?? const <PotretSiang>[])
          .where(
            (p) => lewati(_persen(arah > 0 ? p.tinggi : p.rendah, dasar)),
          )
          .firstOrNull;
      (kini ? sekarang : sempat).add(
        SahamGerak(
          kode: h.kode,
          harga: h.harga,
          ubah: ubah,
          terjauh: terjauh,
          waktuHarga: h.waktuHarga,
          tutupKemarin: dasar,
          lewat: pertama == null ? null : jamWib(pertama.waktuHarga),
        ),
      );
    }
    int banding(double a, double b, String x, String y) {
      final c = (b * arah).compareTo(a * arah);
      return c != 0 ? c : x.compareTo(y);
    }

    sekarang.sort((a, b) => banding(a.ubah, b.ubah, a.kode, b.kode));
    sempat.sort((a, b) => banding(a.terjauh, b.terjauh, a.kode, b.kode));
    return (sekarang: sekarang, sempat: sempat);
  }

  return (naik: sisi(1), turun: sisi(-1));
}
