import '../../core/broker/kategori_broker.dart';
import '../../core/pemindai/baris_dari_bar.dart';
import '../../core/pemindai/pemindai.dart';
import 'harga_repository_contoh.dart';
import 'harian_saham_repository.dart';
import 'universe_repository_contoh.dart';

/// Implementasi contoh: angka dihitung dari bar contoh deterministik. Hanya
/// untuk mode sample dan uji; mode live membaca server (K3).
class HarianSahamRepositoryContoh implements HarianSahamRepository {
  /// Membuat repositori contoh.
  const HarianSahamRepositoryContoh();

  static const _harga = HargaRepositoryContoh();

  /// Kategori contoh untuk beberapa saham (hanya tampil bila ber-B).
  static final Map<String, KategoriBroker> kategoriContoh = {
    'BBCA': KategoriBroker(
      big: KategoriKelompok.dariString('AAD'),
      ritel: KategoriKelompok.dariString('DDA'),
    ),
    'CUAN': KategoriBroker(
      big: KategoriKelompok.dariString('DDD'),
      ritel: KategoriKelompok.dariString('AAA'),
    ),
    'DOOH': KategoriBroker(
      big: KategoriKelompok.dariString('ADD'),
      ritel: KategoriKelompok.dariString('   '),
    ),
    'MMIX': KategoriBroker(
      big: KategoriKelompok.dariString('AAA'),
      ritel: KategoriKelompok.dariString('DDD'),
    ),
  };

  @override
  Future<List<BarisPemindai>> semua() async {
    final universe = await const UniverseRepositoryContoh().saham();
    final hasil = <BarisPemindai>[];
    for (final u in universe) {
      final bar = await _harga.bar(u.ticker);
      hasil.add(
        barisPemindaiDariBar(u.ticker, bar, kategori: kategoriContoh[u.ticker]),
      );
    }
    return hasil;
  }
}
