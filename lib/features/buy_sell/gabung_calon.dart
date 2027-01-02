/// Penggabungan calon dengan watchlist dan harga siang (CM7, CM37), dipakai
/// desktop dan HP. Tanpa tema.
library;

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/status/freshness_status.dart';
import '../../data/models/watchlist_item.dart';

/// Kode di Watchlist dan Broker sekarang (CM7). Tanpa kolom `pilihan`, semua
/// saham aktif dianggap pilihan.
({Set<String> pilihan, Set<String> broker}) daftarSaya(
  List<WatchlistItem> semua,
) {
  final aktif = [
    for (final w in semua)
      if (w.aktif) w,
  ];
  final adaKolom = aktif.any((w) => w.pilihan != null);
  return (
    pilihan: {
      for (final w in aktif)
        if (!adaKolom || w.pilihan == true) w.ticker,
    },
    broker: {
      for (final w in aktif)
        if (w.brokerCollect == true) w.ticker,
    },
  );
}

/// Status harga siang untuk halaman ini. [tampil] false sesudah penutupan hari
/// ini masuk (CM37).
({bool tampil, bool dipakai, FreshnessStatus status}) keadaanHalaman(
  DataSiang siang,
  DateTime? refDate,
) {
  final tampil =
      refDate == null || kunciHari(refDate) < kunciHari(siang.hariIni);
  return (
    tampil: tampil,
    dipakai:
        tampil &&
        refDate != null &&
        siang.status != FreshnessStatus.kosong &&
        siang.status != FreshnessStatus.dimatikan,
    status: siang.status,
  );
}
