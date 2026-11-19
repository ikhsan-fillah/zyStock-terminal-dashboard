import '../models/swing_analisa.dart';

/// Repositori analisa swing. PERLU SKEMA (Q6): `analysis_result` tidak punya
/// kolom entry/SL/TP/keyakinan, jadi sisi live belum bisa dibuat. Dibuat
/// bertahap (P12).
abstract interface class SwingRepository {
  /// Riwayat analisa swing [ticker], terbaru dulu.
  Future<List<SwingAnalisa>> riwayat(String ticker);
}
