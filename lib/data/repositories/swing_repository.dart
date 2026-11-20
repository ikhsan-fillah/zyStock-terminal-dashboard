import '../models/swing_analisa.dart';

/// Repositori analisa swing. PERLU SKEMA (Q6): `analysis_result` tidak punya
/// kolom entry/SL/TP/keyakinan, jadi sisi live belum bisa membaca hasil
/// (permintaan-skema B1). Hanya membaca; aplikasi tidak menulis hasil swing.
abstract interface class SwingRepository {
  /// Semua analisa swing milik pengguna (semua saham), terbaru dulu, paling
  /// banyak [batas]. Kosong bila belum ada. Dipakai untuk daftar saham,
  /// donat, dan riwayat.
  Future<List<SwingAnalisa>> semua({int batas = 200});
}
