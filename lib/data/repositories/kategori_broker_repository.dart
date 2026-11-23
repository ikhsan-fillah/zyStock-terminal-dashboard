import '../../core/broker/kategori_broker.dart';

/// Kategori broker BIG dan RITEL per saham (kontrak PR #3, view
/// `v_broker_kategori`). Hanya membaca. Diurus server (K3); app tidak
/// menghitung kategori dari data mentah.
abstract interface class KategoriBrokerRepository {
  /// Kategori per kode saham. Kode tanpa baris (tidak punya batch broker)
  /// tidak ada di peta. Kosong bila view belum ada.
  Future<Map<String, KategoriBroker>> semua();
}
