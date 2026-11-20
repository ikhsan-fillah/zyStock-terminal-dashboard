import '../models/broker_models.dart';
import '../models/market_signal.dart';
import '../models/ml_cycle.dart';
import '../models/ml_model_info.dart';
import '../models/ml_prediction.dart';
import '../models/news_item.dart';
import '../models/swing_analisa.dart';
import 'berita_repository.dart';
import 'broker_repository.dart';
import 'ml_repository.dart';
import 'swing_repository.dart';

/// Kerangka repositori yang BELUM dibuat. Setiap metode melempar
/// [UnimplementedError] dengan pesan yang menyebut tahapnya, bukan
/// mengembalikan data kosong yang menyesatkan.
UnimplementedError _belum(String apa, String tahap, [String? catatan]) =>
    UnimplementedError(
      '$apa belum dibuat (dikerjakan di $tahap).'
      '${catatan == null ? '' : ' $catatan'}',
    );

/// Kerangka [MlRepository] live (P10).
class MlRepositoryLive implements MlRepository {
  /// Membuat kerangka.
  const MlRepositoryLive();

  @override
  Future<List<MlPrediction>> prediksi(String ticker, {int batas = 30}) =>
      throw _belum('MlRepositoryLive.prediksi', 'P10');

  @override
  Future<List<MlModelInfo>> modelAktif() =>
      throw _belum('MlRepositoryLive.modelAktif', 'P10');

  @override
  Future<List<MlCycle>> siklus(String ticker) => throw _belum(
        'MlRepositoryLive.siklus',
        'P10',
        'PERLU DICEK: nama kolom penanda saham di ml_cycle tidak tercatat '
            'di kontrak data.',
      );

  @override
  Future<List<MarketSignal>> sinyalPasar({int batas = 30}) =>
      throw _belum('MlRepositoryLive.sinyalPasar', 'P10');
}

/// Kerangka [MlRepository] contoh (P10).
class MlRepositoryContoh implements MlRepository {
  /// Membuat kerangka.
  const MlRepositoryContoh();

  @override
  Future<List<MlPrediction>> prediksi(String ticker, {int batas = 30}) =>
      throw _belum('MlRepositoryContoh.prediksi', 'P10');

  @override
  Future<List<MlModelInfo>> modelAktif() =>
      throw _belum('MlRepositoryContoh.modelAktif', 'P10');

  @override
  Future<List<MlCycle>> siklus(String ticker) =>
      throw _belum('MlRepositoryContoh.siklus', 'P10');

  @override
  Future<List<MarketSignal>> sinyalPasar({int batas = 30}) =>
      throw _belum('MlRepositoryContoh.sinyalPasar', 'P10');
}

/// Kerangka [BrokerRepository] live (P11).
class BrokerRepositoryLive implements BrokerRepository {
  /// Membuat kerangka.
  const BrokerRepositoryLive();

  @override
  Future<BrokerRingkasan?> ringkasan(String ticker, {DateTime? tanggal}) =>
      throw _belum(
        'BrokerRepositoryLive.ringkasan',
        'P11',
        'Menunggu jawaban Q5; tabel broker kosong sejak 18 Nov 2026.',
      );
}

/// Kerangka [BrokerRepository] contoh (P11).
class BrokerRepositoryContoh implements BrokerRepository {
  /// Membuat kerangka.
  const BrokerRepositoryContoh();

  @override
  Future<BrokerRingkasan?> ringkasan(String ticker, {DateTime? tanggal}) =>
      throw _belum('BrokerRepositoryContoh.ringkasan', 'P11');
}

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
