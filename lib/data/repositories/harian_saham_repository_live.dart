import '../../core/pemindai/pemindai.dart';
import 'harian_saham_repository.dart';

/// Implementasi live [HarianSahamRepository]. Sumber di server (K3) BELUM ADA:
/// nama view atau tabel (`v_orbit_harian`, `sinyal_harian`) PERLU DICEK dan
/// belum tercatat di `docs/kontrak-data.md`. Sampai itu jelas, daftar kosong,
/// sehingga panel menulis "belum ada angka harian" dan tidak menebak.
class HarianSahamRepositoryLive implements HarianSahamRepository {
  /// Membuat repositori.
  const HarianSahamRepositoryLive();

  @override
  Future<List<BarisPemindai>> semua() async => const [];
}
