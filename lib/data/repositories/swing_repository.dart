import '../models/swing_analisa.dart';
import '../models/swing_status.dart';

/// Repositori analisa swing. PERLU SKEMA (Q6): `analysis_result` tidak punya
/// kolom entry/SL/TP/keyakinan, jadi sisi live belum bisa membaca hasil
/// (permintaan-skema B1). Hanya membaca; aplikasi tidak menulis hasil swing.
abstract interface class SwingRepository {
  /// Semua analisa swing milik pengguna (semua saham), terbaru dulu, paling
  /// banyak [batas]. Kosong bila belum ada. Dipakai untuk daftar saham,
  /// donat, dan riwayat.
  Future<List<SwingAnalisa>> semua({int batas = 200});

  /// Status sentuhan semua analisa (`swing_status`), satu baris per analisa.
  /// Kosong bila belum ada yang dievaluasi. Hanya membaca; aplikasi tidak
  /// menghitung status dari harga (dihitung fungsi SQL di database, USULAN,
  /// belum diterapkan).
  Future<List<SwingStatus>> statusSemua();
}
