import '../models/freshness_row.dart';

/// Repositori daftar saham yang punya data harga (`v_price_freshness`), dasar
/// universe watchlist Detail (N4, K5). Hanya membaca.
abstract interface class UniverseRepository {
  /// Semua baris `v_price_freshness` untuk saham (bukan simbol makro dan bukan
  /// indeks). Penyaringan "riwayat 5 tahun" dilakukan pemanggil dari `nBars`.
  Future<List<FreshnessRow>> saham();
}
