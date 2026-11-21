import 'json_helper.dart';

/// Satu bar harian dari `price_history` (kunci `(ticker, trade_date)`).
///
/// Harga bisa null (data kosong ditampilkan "-", bukan 0). `volume` dalam
/// LEMBAR, bukan lot (1 lot = 100 lembar). Harga belum tentu disesuaikan
/// aksi korporasi (Q12, belum diverifikasi).
class PriceBar {
  /// Membuat bar.
  const PriceBar({
    required this.ticker,
    required this.tradeDate,
    this.open,
    this.high,
    this.low,
    this.close,
    this.volume,
    this.source,
    this.fetchedAt,
  });

  /// Membaca baris `price_history`. Wajib: `ticker`, `trade_date`.
  factory PriceBar.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return PriceBar(
      ticker: p.teks('ticker'),
      tradeDate: p.tanggal('trade_date'),
      open: p.desimalOpsional('open_price'),
      high: p.desimalOpsional('high_price'),
      low: p.desimalOpsional('low_price'),
      close: p.desimalOpsional('close_price'),
      volume: p.bulatOpsional('volume'),
      source: p.teksOpsional('source'),
      fetchedAt: p.waktuOpsional('fetched_at'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'price_history';

  /// Kolom untuk `select(...)`, disebut satu per satu.
  static const String kolomSelect =
      'ticker, trade_date, open_price, high_price, low_price, close_price, '
      'volume, source, fetched_at';

  /// Kode saham atau simbol makro (mis. `^JKSE`).
  final String ticker;

  /// Tanggal bursa.
  final DateTime tradeDate;

  /// Harga buka (`open_price`).
  final double? open;

  /// Harga tertinggi (`high_price`).
  final double? high;

  /// Harga terendah (`low_price`).
  final double? low;

  /// Harga tutup (`close_price`).
  final double? close;

  /// Volume dalam LEMBAR.
  final int? volume;

  /// Sumber (selalu `yahoo`).
  final String? source;

  /// Waktu pengambilan.
  final DateTime? fetchedAt;

  /// Apakah keempat harga OHLC ada (syarat untuk dipakai indikator).
  bool get lengkap =>
      open != null && high != null && low != null && close != null;
}
