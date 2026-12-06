import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/market_signal.dart';
import '../models/ml_cycle.dart';
import '../models/ml_model_info.dart';
import '../models/ml_prediction.dart';
import '../supabase/ambil_berhalaman.dart';
import 'ml_repository.dart';

/// Implementasi live [MlRepository]. HANYA `select`; kolom disebut satu per
/// satu dari model, tanpa `select('*')` dan tanpa `ml_model.params`.
/// RLS: `ml_prediction` hanya baris milik pengguna login.
class MlRepositoryLive implements MlRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const MlRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Memuat prediksi selesai lewat [ambil] (berhalaman, urutan menurun pada
  /// tanggal lalu saham agar deterministik). Dipisah dari klien supaya bisa
  /// diuji dengan server tiruan.
  static Future<List<MlPrediction>> muatPrediksiSelesai(
    Future<List<Map<String, dynamic>>> Function(int dari, int sampai) ambil, {
    required int batas,
  }) async {
    final baris = await ambilBerhalaman(ambil, maksBaris: batas);
    return [for (final b in baris) MlPrediction.fromJson(b)];
  }

  @override
  Future<List<MlPrediction>> prediksi(
    String ticker, {
    int batas = 30,
    String? modelVersion,
  }) async {
    var kueri = _klien
        .from(MlPrediction.tabel)
        .select(MlPrediction.kolomSelect)
        .eq('ticker', ticker);
    if (modelVersion != null) kueri = kueri.eq('model_version', modelVersion);
    final baris = await kueri
        // Eksplisit: arah urutan bawaan berbeda antar versi paket.
        .order('trade_date', ascending: false)
        .limit(batas);
    return [for (final b in baris) MlPrediction.fromJson(b)];
  }

  @override
  Future<List<MlPrediction>> prediksiSelesai(
    String modelVersion, {
    int batas = 5000,
  }) =>
      muatPrediksiSelesai(
        (dari, sampai) => _klien
            .from(MlPrediction.tabel)
            .select(MlPrediction.kolomRekamJejak)
            .eq('model_version', modelVersion)
            .not('outcome_win', 'is', null)
            .order('trade_date', ascending: false)
            .order('ticker', ascending: true)
            .range(dari, sampai),
        batas: batas,
      );

  @override
  Future<List<MlPrediction>> prediksiKalibrasi(
    String modelVersion, {
    int batas = 5000,
  }) =>
      muatPrediksiSelesai(
        (dari, sampai) => _klien
            .from(MlPrediction.tabel)
            .select(MlPrediction.kolomKalibrasi)
            .eq('model_version', modelVersion)
            .not('outcome_date', 'is', null)
            .order('trade_date', ascending: false)
            .order('ticker', ascending: true)
            .range(dari, sampai),
        batas: batas,
      );

  @override
  Future<List<MlModelInfo>> modelAktif() async {
    final baris = await _klien
        .from(MlModelInfo.tabel)
        .select(MlModelInfo.kolomSelect)
        .eq('is_active', true);
    return [for (final b in baris) MlModelInfo.fromJson(b)];
  }

  @override
  Future<List<MlModelInfo>> semuaModel() async {
    final baris = await _klien
        .from(MlModelInfo.tabel)
        .select(MlModelInfo.kolomSelect)
        .order('trained_at', ascending: false);
    return [for (final b in baris) MlModelInfo.fromJson(b)];
  }

  @override
  Future<List<MlCycle>> siklus(String ticker) => throw UnimplementedError(
        'MlRepositoryLive.siklus belum dibuat. PERLU DICEK: nama kolom '
        'penanda saham di ml_cycle tidak tercatat di kontrak data '
        '(docs/permintaan-skema.md A1).',
      );

  @override
  Future<List<MarketSignal>> sinyalPasar({int batas = 30}) async {
    final baris = await _klien
        .from(MarketSignal.tabel)
        .select(MarketSignal.kolomSelect)
        .order('trade_date', ascending: false)
        .limit(batas);
    return [for (final b in baris) MarketSignal.fromJson(b)];
  }
}
