import '../models/swing_analisa.dart';
import '../models/swing_status.dart';

/// Repositori analisa swing. Hanya membaca: sumbernya tabel `swing_analisa`
/// (skema B1, sudah ada) dan `swing_status`. Penulisan analisa otomatis versi B
/// (satu-satunya insert ke `swing_analisa`) ada di `AnalisaBRepository`, bukan
/// di sini, supaya cache dan fake HP tidak ikut berubah.
abstract interface class SwingRepository {
  /// Semua analisa swing milik pengguna (semua saham), terbaru dulu, paling
  /// banyak [batas]. Kosong bila belum ada. Dipakai untuk daftar saham,
  /// donat, dan riwayat.
  Future<List<SwingAnalisa>> semua({int batas = 200});

  /// Status sentuhan semua analisa (`swing_status`), satu baris per analisa.
  /// Kosong bila belum ada yang dievaluasi. Hanya membaca; aplikasi tidak
  /// menghitung status dari harga (dihitung fungsi SQL di database).
  Future<List<SwingStatus>> statusSemua();
}
