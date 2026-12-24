import '../models/kondisi_jenuh_harian.dart';

/// Kondisi jenuh bawah semua saham untuk Pemindai dan watchlist Detail
/// (JB16 sampai JB19). Hanya membaca; mode live membaca hitungan server (K3).
abstract interface class KondisiJenuhRepository {
  /// Satu baris per saham. Kosong bila tabelnya belum ada atau belum diisi
  /// (JB17).
  Future<List<KondisiJenuhHarian>> semua();
}
