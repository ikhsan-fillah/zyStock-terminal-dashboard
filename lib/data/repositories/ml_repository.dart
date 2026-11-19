import '../models/market_signal.dart';
import '../models/ml_cycle.dart';
import '../models/ml_model_info.dart';
import '../models/ml_prediction.dart';

/// Repositori ML (`ml_prediction`, `ml_cycle`, `ml_model`, `market_signal`).
/// Hanya membaca. Kolom disebut satu per satu, tidak pernah `select('*')`,
/// dan `ml_model.params` tidak dibaca. Dibuat bertahap (P10).
abstract interface class MlRepository {
  /// Prediksi terbaru untuk [ticker], urut tanggal menurun, paling banyak
  /// [batas].
  Future<List<MlPrediction>> prediksi(String ticker, {int batas = 30});

  /// Model yang aktif.
  Future<List<MlModelInfo>> modelAktif();

  /// Siklus ML untuk [ticker].
  Future<List<MlCycle>> siklus(String ticker);

  /// Sinyal pasar IHSG. Boleh kosong.
  Future<List<MarketSignal>> sinyalPasar({int batas = 30});
}
