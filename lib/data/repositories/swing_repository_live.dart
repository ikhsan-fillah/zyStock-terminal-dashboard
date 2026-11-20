import '../models/swing_analisa.dart';
import 'swing_repository.dart';

/// Implementasi live [SwingRepository].
///
/// **Sengaja tidak membaca database.** Satu-satunya tabel yang menyebut
/// analisa adalah `analysis_result`, yang tidak punya level (entry, SL, TP1,
/// TP2), keyakinan, atau hasil (Q6, permintaan-skema B1), dan tidak ada kolom
/// yang membedakan analisa Claude dari catatan otomatis. Menafsirkan teks
/// `kondisi` atau `technical_note` menjadi level harga akan mengarang angka,
/// jadi hasilnya selalu "belum ada analisa". Ganti isi kelas ini setelah
/// skemanya diputuskan.
class SwingRepositoryLive implements SwingRepository {
  /// Membuat repositori.
  const SwingRepositoryLive();

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async => const [];
}
