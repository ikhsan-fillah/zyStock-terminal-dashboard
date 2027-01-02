import '../../core/orbit/orbit_model.dart';

/// Data tab Orbit: 11 hari bursa terakhir per saham, sektor, dan IHSG
/// (`v_orbit_harian`, K3). Hanya membaca. Penanda B dan kategori broker
/// digabung oleh pemanggil.
abstract interface class OrbitRepository {
  /// Membaca snapshot. Melempar bila gagal (panel menulis "Gagal memuat data
  /// orbit" dengan tombol coba lagi); kosong bila view belum ada.
  Future<OrbitSnapshot> baca();
}
