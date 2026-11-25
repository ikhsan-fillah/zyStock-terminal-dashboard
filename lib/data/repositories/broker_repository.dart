import '../../core/broker/flow/seri_flow.dart';
import '../models/broker_models.dart';

/// Repositori broker summary. Bentuk USULAN sampai Q5 dijawab. Dibuat bertahap
/// (P11); rentang dan investor dipetakan ke `broker_capture_batch` (23 Nov 2026).
abstract interface class BrokerRepository {
  /// Ringkasan broker [ticker] pada [tanggal] (null = terbaru), atau null bila
  /// belum ada data.
  ///
  /// [rentang] adalah label batch (`Latest`, `7D`, `1M`, `3M`). [investor]
  /// adalah `all` atau `foreign`. Selain Latest/all, [tanggal] diabaikan:
  /// yang dipakai batch terbaru untuk rentang itu. Batch yang ada tetapi
  /// tanpa baris (terminal melaporkan nol transaksi) dikembalikan sebagai
  /// ringkasan kosong, BUKAN null: "0" berbeda dari "tidak ada data".
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  });

  /// Net harian per broker [ticker], paling banyak [jumlahHari] hari bursa
  /// terakhir, urut naik (USULAN, D3). Hari yang tidak tertangkap tidak ada
  /// di daftar. Null bila saham tidak punya data sama sekali.
  Future<List<HariFlow>?> seriFlow(String ticker, {int jumlahHari = 15});
}
