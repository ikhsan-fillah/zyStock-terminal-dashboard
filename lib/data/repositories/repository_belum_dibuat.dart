import '../models/news_item.dart';
import '../models/swing_analisa.dart';
import 'berita_repository.dart';
import 'swing_repository.dart';

/// Kerangka repositori yang BELUM dibuat. Setiap metode melempar
/// [UnimplementedError] dengan pesan yang menyebut tahapnya, bukan
/// mengembalikan data kosong yang menyesatkan.
UnimplementedError _belum(String apa, String tahap, [String? catatan]) =>
    UnimplementedError(
      '$apa belum dibuat (dikerjakan di $tahap).'
      '${catatan == null ? '' : ' $catatan'}',
    );

/// Kerangka [SwingRepository] live (P12).
class SwingRepositoryLive implements SwingRepository {
  /// Membuat kerangka.
  const SwingRepositoryLive();

  @override
  Future<List<SwingAnalisa>> riwayat(String ticker) => throw _belum(
        'SwingRepositoryLive.riwayat',
        'P12',
        'PERLU SKEMA (Q6): analysis_result tidak punya kolom entry/SL/TP.',
      );
}

/// Kerangka [SwingRepository] contoh (P12).
class SwingRepositoryContoh implements SwingRepository {
  /// Membuat kerangka.
  const SwingRepositoryContoh();

  @override
  Future<List<SwingAnalisa>> riwayat(String ticker) =>
      throw _belum('SwingRepositoryContoh.riwayat', 'P12');
}

/// Kerangka [BeritaRepository] live (P13).
class BeritaRepositoryLive implements BeritaRepository {
  /// Membuat kerangka.
  const BeritaRepositoryLive();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) =>
      throw _belum(
        'BeritaRepositoryLive.berita',
        'P13',
        'PERLU SKEMA (Q8): market_news kosong dan tanpa kolom kode saham.',
      );
}

/// Kerangka [BeritaRepository] contoh (P13).
class BeritaRepositoryContoh implements BeritaRepository {
  /// Membuat kerangka.
  const BeritaRepositoryContoh();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) =>
      throw _belum('BeritaRepositoryContoh.berita', 'P13');
}
