import '../models/broker_models.dart';

/// Repositori broker summary. Bentuk USULAN sampai Q5 dijawab; tabel broker
/// kosong sejak 18 Nov 2026. Dibuat bertahap (P11).
abstract interface class BrokerRepository {
  /// Ringkasan broker [ticker] pada [tanggal] (null = terbaru), atau null bila
  /// belum ada data.
  Future<BrokerRingkasan?> ringkasan(String ticker, {DateTime? tanggal});
}
