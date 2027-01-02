import '../models/market_signal.dart';
import '../models/ml_cycle.dart';
import '../models/ml_model_info.dart';
import '../models/ml_prediction.dart';

/// Repositori ML (`ml_prediction`, `ml_cycle`, `ml_model`, `market_signal`).
/// Hanya membaca. Kolom disebut satu per satu, tidak pernah `select('*')`,
/// dan `ml_model.params` tidak dibaca.
abstract interface class MlRepository {
  /// Prediksi terbaru untuk [ticker], urut tanggal menurun, paling banyak
  /// [batas]. [modelVersion] (opsional) membatasi ke satu versi model.
  Future<List<MlPrediction>> prediksi(
    String ticker, {
    int batas = 30,
    String? modelVersion,
  });

  /// Prediksi yang SUDAH selesai (hasil nyata terisi) milik [modelVersion]
  /// untuk semua saham, dipakai menghitung rekam jejak. Hanya kolom yang
  /// dibutuhkan terisi. Paling banyak [batas] baris.
  Future<List<MlPrediction>> prediksiSelesai(
    String modelVersion, {
    int batas = 5000,
  });

  /// Prediksi yang SUDAH selesai milik [modelVersion] untuk semua saham,
  /// hanya kolom kalibrasi (`MlPrediction.kolomKalibrasi`: skor, base rate, dan
  /// `outcome_hit_upper`). Dipakai kalibrasi skor. Paling banyak [batas] baris.
  Future<List<MlPrediction>> prediksiKalibrasi(
    String modelVersion, {
    int batas = 5000,
  });

  /// Model yang aktif.
  Future<List<MlModelInfo>> modelAktif();

  /// Semua model (aktif dan kandidat), tanpa kolom `params`.
  Future<List<MlModelInfo>> semuaModel();

  /// Siklus ML untuk [ticker].
  Future<List<MlCycle>> siklus(String ticker);

  /// Sinyal pasar IHSG. Boleh kosong.
  Future<List<MarketSignal>> sinyalPasar({int batas = 30});
}
