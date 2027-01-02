import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ml/kalibrasi.dart';
import '../../core/ml/model_produksi.dart';
import '../../data/models/ml_prediction.dart';
import '../../data/repositories/providers.dart';
import '../utama/ml/data_ml.dart';

/// Kalibrasi skor model produksi: versi model dan hasil per bin.
class DataKalibrasi {
  /// Membuat data kalibrasi.
  const DataKalibrasi({
    required this.versiModel,
    required this.hasil,
    this.hasilTerbaru,
    this.modelDimatikan = false,
  });

  /// Versi model produksi yang dipakai, null bila model produksi tidak ada.
  final String? versiModel;

  /// Hasil per bin (kosong bila tidak ada model atau tidak ada prediksi
  /// selesai).
  final HasilKalibrasi hasil;

  /// Tanggal hasil nyata (`outcome_date`) paling baru di antara baris yang
  /// dibaca, null bila tidak ada.
  final DateTime? hasilTerbaru;

  /// Tidak ada model produksi aktif, tetapi ada model berawalan produksi
  /// yang dinonaktifkan (bukan kandidat). USULAN arti "dimatikan".
  final bool modelDimatikan;
}

/// Mengubah [prediksi] menjadi pasangan masukan kalibrasi. Hasil nyata yang
/// dipakai: `outcome_hit_upper` (batas atas tersentuh lebih dulu; konfirmasi
/// Ikhsan 6 Des 2026), bukan `outcome_win`, yang dihitung dari hasil bersih
/// setelah biaya.
List<PasanganKalibrasi> pasanganKalibrasi(Iterable<MlPrediction> prediksi) => [
      for (final p in prediksi)
        (
          probUp: p.probUp,
          tersentuhAtas: p.outcomeHitUpper,
          baseRate: p.baseRate,
        ),
    ];

/// Apakah [k] tidak punya produksi aktif tetapi punya model berawalan produksi
/// yang tidak aktif dan bukan kandidat (`-cand`).
bool produksiDimatikan(KelompokModel k) =>
    k.produksi == null &&
    k.kandidat.any((m) =>
        berawalanProduksi(m.version) &&
        m.isActive == false &&
        !m.version.endsWith(akhiranKandidat));

/// Tanggal `outcome_date` terbaru di [prediksi], null bila tidak ada.
DateTime? hasilTerbaruDari(Iterable<MlPrediction> prediksi) {
  DateTime? terbaru;
  for (final p in prediksi) {
    final d = p.outcomeDate;
    if (d != null && (terbaru == null || d.isAfter(terbaru))) terbaru = d;
  }
  return terbaru;
}

/// Kalibrasi skor model produksi aktif, lintas semua saham milik pengguna.
/// Hanya satu versi model (tanpa mencampur kandidat). Galat baca dibiarkan
/// naik sebagai status galat, tanpa pengulangan otomatis.
final kalibrasiMlProvider = FutureProvider<DataKalibrasi>((ref) async {
  final kelompok = await ref.watch(kelompokModelProvider.future);
  final versi = kelompok.produksi?.version;
  if (versi == null) {
    return DataKalibrasi(
      versiModel: null,
      hasil: hitungKalibrasi(const []),
      modelDimatikan: produksiDimatikan(kelompok),
    );
  }
  final baris =
      await ref.watch(mlRepositoryProvider).prediksiKalibrasi(versi);
  return DataKalibrasi(
    versiModel: versi,
    hasil: hitungKalibrasi(pasanganKalibrasi(baris)),
    hasilTerbaru: hasilTerbaruDari(baris),
  );
}, retry: (_, _) => null);
