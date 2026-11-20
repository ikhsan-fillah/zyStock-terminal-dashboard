import '../models/hasil_cek.dart';

/// Smoke test koneksi: bukti bahwa kunci, login, dan RLS bekerja. Hanya
/// membaca.
abstract interface class CekKoneksiRepository {
  /// Menjalankan tiga langkah cek. Tidak melempar; kegagalan per langkah
  /// dikembalikan sebagai `CekGagal`.
  Future<HasilCek> jalankan();
}
