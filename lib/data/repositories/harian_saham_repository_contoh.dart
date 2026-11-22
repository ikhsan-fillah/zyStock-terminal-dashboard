import '../../core/broker/kategori_broker.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/sinyal.dart';
import '../../features/utama/chart/data_chart.dart';
import '../../features/utama/teknikal/data_teknikal.dart';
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
  static final Map<String, KategoriBroker> _kategori = {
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
      final t = hitungTeknikalDariBar(u.ticker, bar);
      final r = t?.ringkasan;
      final chart = DataChart.dari(u.ticker, bar);
      final tutup = r?.tutup;
      final n = chart.jumlah;
      double? ubah;
      if (n >= 2) {
        final sebelum = chart.bar[n - 2].close!;
        if (sebelum != 0) ubah = (chart.bar[n - 1].close! - sebelum) / sebelum * 100;
      }
      double? vs(double? ma) =>
          (tutup == null || ma == null || ma == 0) ? null : (tutup - ma) / ma * 100;
      hasil.add(
        BarisPemindai(
          kode: u.ticker,
          tanggal: chart.bar.isEmpty ? null : chart.bar.last.tradeDate,
          tutup: tutup,
          ubahPct: ubah,
          vsMa20Pct: vs(r?.ma20),
          vsMa50Pct: vs(r?.ma50),
          stochK: chart.stochK.lastOrNull,
          volumeRasio: r?.volumeRasio,
          kategori: _kategori[u.ticker],
          sinyal: hitungSinyalContoh(
            tutup: tutup,
            ma20: r?.ma20,
            ma50: r?.ma50,
            stochK: chart.stochK.lastOrNull,
            stochD: chart.stochD.lastOrNull,
            macd: chart.macdGaris.lastOrNull,
            macdSinyal: chart.macdSinyal.lastOrNull,
            volumeRasio: r?.volumeRasio,
            ubahPct: ubah,
          ),
        ),
      );
    }
    return hasil;
  }
}
