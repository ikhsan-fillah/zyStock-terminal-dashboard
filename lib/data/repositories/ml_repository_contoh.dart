import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/kode_saham.dart';
import '../models/market_signal.dart';
import '../models/ml_cycle.dart';
import '../models/ml_model_info.dart';
import '../models/ml_prediction.dart';
import 'harga_repository_contoh.dart';
import 'ml_repository.dart';

/// Versi model produksi contoh (sama bentuknya dengan produksi nyata).
const String versiProduksiContoh = 'ml-logit-ta-tb10-2026-11-01';

/// Saham contoh yang punya prediksi (bukan data pasar). Selain ini, kode
/// biasa juga mendapat prediksi contoh, kecuali [kodeTanpaDataContoh],
/// [kodeBaruContoh], dan IHSG.
const List<String> sahamPrediksiContoh = ['BBCA', 'CUAN', 'DOOH', 'MMIX'];

/// Jumlah prediksi contoh per saham (hari bursa terakhir).
const int jumlahPrediksiContoh = 12;

/// Base rate contoh.
const double baseRateContoh = 0.272;

/// Implementasi contoh [MlRepository]: prediksi deterministik dari bar
/// contoh, tanpa jaringan. BUKAN keluaran model nyata. Hasil nyata dihitung
/// dari bar contoh sesudahnya (buka hari berikutnya sampai penutupan hari ke-10,
/// biaya 0,4%), jadi hanya prediksi tertua yang sudah selesai.
class MlRepositoryContoh implements MlRepository {
  /// Membuat repositori contoh.
  const MlRepositoryContoh();

  static bool _punyaPrediksi(String ticker) =>
      !isIndeks(ticker) &&
      ticker != kodeTanpaDataContoh &&
      ticker != kodeBaruContoh;

  /// Prediksi contoh untuk [ticker], urut tanggal MENAIK.
  static List<MlPrediction> buat(String ticker) {
    if (!_punyaPrediksi(ticker)) return const [];
    final bar = buatBarContoh(ticker);
    final n = bar.length;
    return [
      for (var i = n - jumlahPrediksiContoh; i < n; i++) _satu(ticker, bar, i),
    ];
  }

  static MlPrediction _satu(String ticker, List<BarContoh> bar, int i) {
    final b = bar[i];
    final u = ((b.close * 31 + i * 17) % 100) / 100;
    final prob = 0.18 + u * 0.24;
    final sinyal = prob >= baseRateContoh + 0.05
        ? SinyalMl.peluang
        : prob <= baseRateContoh - 0.05
            ? SinyalMl.risiko
            : SinyalMl.netral;
    final upper = 0.045 + u * 0.02;
    final lower = 0.045 + (1 - u) * 0.02;

    DateTime? tanggalHasil;
    double? masuk;
    double? keluar;
    double? ret;
    bool? menang;
    bool? kenaAtas;
    if (i + 10 <= bar.length - 1) {
      masuk = bar[i + 1].open;
      keluar = bar[i + 10].close;
      ret = keluar / masuk - 1 - 0.004;
      menang = ret > 0;
      tanggalHasil = bar[i + 10].tanggal;
      final batas = b.close * (1 + upper);
      kenaAtas = [for (var j = i + 1; j <= i + 10; j++) bar[j].high]
          .any((h) => h >= batas);
    }

    return MlPrediction(
      ticker: ticker,
      tradeDate: b.tanggal,
      modelVersion: versiProduksiContoh,
      horizonDays: 10,
      probUp: prob,
      baseRate: baseRateContoh,
      signal: sinyal,
      upperPct: upper,
      lowerPct: lower,
      closePrice: b.close,
      // Nama fitur contoh (bukan nama fitur model nyata).
      drivers: [
        MlDriver(feature: 'fitur_contoh_a', value: 0.5 + u, contribution: 0.42 * (u - 0.4)),
        MlDriver(feature: 'fitur_contoh_b', value: 1.2 - u, contribution: -0.31 * (0.7 - u)),
        MlDriver(feature: 'fitur_contoh_c', value: 30 + 40 * u, contribution: 0.18 * (u - 0.5)),
        MlDriver(feature: 'fitur_contoh_d', value: -0.4 + u, contribution: -0.09),
      ],
      outcomeDate: tanggalHasil,
      outcomeEntry: masuk,
      outcomeExit: keluar,
      outcomeRetNet: ret,
      outcomeWin: menang,
      outcomeHitUpper: kenaAtas,
    );
  }

  @override
  Future<List<MlPrediction>> prediksi(
    String ticker, {
    int batas = 30,
    String? modelVersion,
  }) async {
    if (modelVersion != null && modelVersion != versiProduksiContoh) {
      return const [];
    }
    final semua = buat(ticker).reversed.toList();
    return semua.length > batas ? semua.sublist(0, batas) : semua;
  }

  @override
  Future<List<MlPrediction>> prediksiSelesai(
    String modelVersion, {
    int batas = 5000,
  }) async {
    if (modelVersion != versiProduksiContoh) return const [];
    return [
      for (final k in sahamPrediksiContoh)
        for (final p in buat(k))
          if (p.outcomeWin != null) p,
    ];
  }

  @override
  Future<List<MlPrediction>> prediksiKalibrasi(
    String modelVersion, {
    int batas = 5000,
  }) async {
    if (modelVersion != versiProduksiContoh) return const [];
    return [
      for (final p in _kalibrasiContoh())
        MlPrediction(
          ticker: p.ticker,
          tradeDate: p.tradeDate,
          modelVersion: p.modelVersion,
          probUp: p.probUp,
          baseRate: p.baseRate,
          outcomeDate: p.outcomeDate,
          outcomeHitUpper: p.outcomeHitUpper,
        ),
    ];
  }

  /// Data contoh kalibrasi: cukup banyak untuk melihat bentuk panel (BUKAN
  /// keluaran model nyata). Skor tersebar 0,05 sampai 0,60; hasil nyata
  /// ditentukan deterministik dari skor dan urutan, bukan dari bar.
  static List<MlPrediction> _kalibrasiContoh() => [
        for (var i = 0; i < 120; i++)
          () {
            final skor = 0.05 + ((i * 37) % 56) / 100;
            // Peluang sentuh contoh: naik pelan terhadap skor.
            final peluang = 0.10 + skor * 0.55;
            final sentuh = ((i * 53) % 100) / 100 < peluang;
            return MlPrediction(
              ticker: sahamPrediksiContoh[i % sahamPrediksiContoh.length],
              tradeDate: DateTime.utc(2026, 9, 1).add(Duration(days: i)),
              modelVersion: versiProduksiContoh,
              probUp: skor,
              baseRate: baseRateContoh,
              outcomeDate: DateTime.utc(2026, 9, 15).add(Duration(days: i)),
              outcomeHitUpper: sentuh,
            );
          }(),
      ];

  static final List<MlModelInfo> _model = [
    MlModelInfo(
      version: versiProduksiContoh,
      trainedAt: DateTime.utc(2026, 11, 1),
      horizonDays: 10,
      isActive: true,
    ),
    MlModelInfo(
      version: 'ml-ta5-2026-11-06',
      trainedAt: DateTime.utc(2026, 11, 6),
      horizonDays: 5,
      isActive: true,
    ),
    MlModelInfo(
      version: 'ml-rev10-2026-11-06',
      trainedAt: DateTime.utc(2026, 11, 6),
      horizonDays: 10,
      isActive: true,
    ),
    // Bentuk metrics.gate belum diketahui (PERLU DICEK), jadi contoh tidak
    // mengarangnya: kandidat contoh tanpa kunci gate.
    MlModelInfo(
      version: 'ml-ihsg-tb5-2026-10-31-cand',
      trainedAt: DateTime.utc(2026, 10, 31),
      horizonDays: 5,
      isActive: false,
      metrics: const {'folds': <Object?>[]},
    ),
  ];

  @override
  Future<List<MlModelInfo>> modelAktif() async =>
      [for (final m in _model) if (m.isActive == true) m];

  @override
  Future<List<MlModelInfo>> semuaModel() async => _model;

  @override
  Future<List<MlCycle>> siklus(String ticker) async => const [];

  @override
  Future<List<MarketSignal>> sinyalPasar({int batas = 30}) async => const [];
}
