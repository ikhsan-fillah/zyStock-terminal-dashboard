import '../models/freshness_row.dart';
import '../models/price_bar.dart';

/// Repositori harga harian (`price_history`) dan kesegarannya
/// (`v_price_freshness`). Hanya membaca.
abstract interface class HargaRepository {
  /// Bar harian terbaru untuk [ticker], paling banyak [jumlah] (bawaan 1.300,
  /// kira-kira 5 tahun), diurutkan NAIK (terlama dulu). Kosong bila kode tidak
  /// punya data. `volume` dalam LEMBAR.
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300});

  /// Baris `v_price_freshness` untuk [ticker], atau null bila view tidak punya
  /// baris untuk kode itu.
  Future<FreshnessRow?> kesegaran(String ticker);
}
