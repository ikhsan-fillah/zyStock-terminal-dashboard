import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ml/kalibrasi.dart';
import '../../data/models/ml_prediction.dart';
import '../../data/repositories/providers.dart';
import '../utama/ml/data_ml.dart';

/// Kalibrasi skor model produksi: versi model dan hasil per bin.
class DataKalibrasi {
  /// Membuat data kalibrasi.
  const DataKalibrasi({required this.versiModel, required this.hasil});

  /// Versi model produksi yang dipakai, null bila model produksi tidak ada.
  final String? versiModel;

  /// Hasil per bin (kosong bila tidak ada model atau tidak ada prediksi
  /// selesai).
  final HasilKalibrasi hasil;
}

/// Mengubah [prediksi] menjadi pasangan masukan kalibrasi. Hasil nyata yang
/// dipakai: `outcome_hit_upper` (bukan `outcome_win`, yang dihitung dari hasil
/// bersih setelah biaya).
List<PasanganKalibrasi> pasanganKalibrasi(Iterable<MlPrediction> prediksi) => [
      for (final p in prediksi)
        (
          probUp: p.probUp,
          tersentuhAtas: p.outcomeHitUpper,
          baseRate: p.baseRate,
        ),
    ];

/// Kalibrasi skor model produksi aktif, lintas semua saham milik pengguna.
/// Hanya satu versi model (tanpa mencampur kandidat). Galat baca dibiarkan
/// naik sebagai status galat, tanpa pengulangan otomatis.
final kalibrasiMlProvider = FutureProvider<DataKalibrasi>((ref) async {
  final kelompok = await ref.watch(kelompokModelProvider.future);
  final versi = kelompok.produksi?.version;
  if (versi == null) {
    return DataKalibrasi(versiModel: null, hasil: hitungKalibrasi(const []));
  }
  final baris =
      await ref.watch(mlRepositoryProvider).prediksiKalibrasi(versi);
  return DataKalibrasi(
    versiModel: versi,
    hasil: hitungKalibrasi(pasanganKalibrasi(baris)),
  );
}, retry: (_, _) => null);
