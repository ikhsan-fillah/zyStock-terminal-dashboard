import '../models/price_bar.dart';

/// Kemampuan tambahan repositori harga: mengambil bar yang lebih LAMA dari
/// tanggal tertentu, supaya "muat bar lebih lama" di HP hanya mengunduh
/// selisihnya (REV7, 9 Des 2026), bukan seluruh riwayat lagi. Hanya membaca.
abstract interface class HargaBarLama {
  /// Paling banyak [jumlah] bar dengan `trade_date` SEBELUM [sebelum] (bar
  /// terlama yang sudah dimiliki), diurutkan NAIK (terlama dulu). Kosong bila
  /// riwayat sudah habis. `volume` dalam LEMBAR.
  Future<List<PriceBar>> barSebelum(
    String ticker,
    DateTime sebelum, {
    required int jumlah,
  });
}
