/// Bacaan borongan untuk ringkasan malam HP. Hanya membaca.
library;

import '../models/freshness_row.dart';

/// Repositori kesegaran harga dan cakupan broker banyak saham sekaligus.
abstract interface class RingkasanRepository {
  /// Baris `v_price_freshness` untuk [kode]. Kode tanpa baris tidak ada di
  /// hasil.
  Future<List<FreshnessRow>> kesegaran(List<String> kode);

  /// Kode di antara [kode] yang punya tangkapan broker harian untuk
  /// [tanggal] (tangkapan "janggal" tidak dihitung).
  Future<Set<String>> brokerMasuk(DateTime tanggal, List<String> kode);
}
