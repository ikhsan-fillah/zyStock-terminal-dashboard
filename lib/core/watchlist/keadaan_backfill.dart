/// Keadaan saham yang riwayatnya kurang dari [minimumBarRiwayat]. Murni Dart.
library;

import 'riwayat.dart';

/// Percobaan maksimum job backfill di server (sql/022).
const int maksPercobaanBackfill = 3;

/// Keadaan tampilan saham yang riwayatnya belum cukup.
enum KeadaanBackfill {
  /// Riwayat sedang diambil otomatis (percobaan belum habis).
  menunggu,

  /// Percobaan habis dan tidak ada satu pun bar: kode kemungkinan salah.
  tidakAdaDiYahoo,

  /// Percobaan habis dan hanya ada 1 sampai 59 bar (mis. IPO baru).
  riwayatPendek,
}

/// Menentukan keadaan dari [percobaan] (null = belum ada baris di
/// `backfill_saham`) dan [nBars] (jumlah bar di `price_history`; null = belum
/// diketahui, dianggap 0). Null bila bar sudah cukup (bukan keadaan backfill).
KeadaanBackfill? keadaanBackfill({int? percobaan, int? nBars}) {
  final n = nBars ?? 0;
  if (n >= minimumBarRiwayat) return null;
  if ((percobaan ?? 0) < maksPercobaanBackfill) return KeadaanBackfill.menunggu;
  return n == 0
      ? KeadaanBackfill.tidakAdaDiYahoo
      : KeadaanBackfill.riwayatPendek;
}
