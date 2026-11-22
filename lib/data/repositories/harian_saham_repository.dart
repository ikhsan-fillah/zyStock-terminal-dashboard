import '../../core/pemindai/pemindai.dart';

/// Angka harian semua saham untuk Pemindai dan Peta panas (N9). Hanya
/// membaca. Per K3 (22 Nov 2026) angka dihitung di server; app tidak
/// menghitung ulang untuk daftar ini. Penanda B digabung oleh pemanggil.
abstract interface class HarianSahamRepository {
  /// Satu baris per saham universe. Kosong bila belum ada angka harian.
  Future<List<BarisPemindai>> semua();
}
