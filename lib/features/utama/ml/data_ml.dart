import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ml/model_produksi.dart';
import '../../../core/ml/rekam_jejak.dart';
import '../../../data/models/market_signal.dart';
import '../../../data/models/ml_model_info.dart';
import '../../../data/models/ml_prediction.dart';
import '../../../data/repositories/providers.dart';

/// Semua model di `ml_model` (aktif dan kandidat, tanpa `params`). Tanpa
/// pengulangan otomatis: galat ditampilkan di panel.
final modelMlProvider = FutureProvider<List<MlModelInfo>>(
  (ref) => ref.watch(mlRepositoryProvider).semuaModel(),
  retry: (_, _) => null,
);

/// Model dikelompokkan untuk tampilan.
class KelompokModel {
  /// Membuat kelompok.
  const KelompokModel({
    required this.produksi,
    required this.lainAktif,
    required this.kandidat,
  });

  /// Model produksi (awalan `ml-logit-ta-tb10`, aktif, bukan kandidat), atau
  /// null bila tidak ada.
  final MlModelInfo? produksi;

  /// Model aktif selain produksi (mis. `ml-ta5`, `ml-rev10`).
  final List<MlModelInfo> lainAktif;

  /// Kandidat: tidak aktif atau versi berakhiran `-cand`.
  final List<MlModelInfo> kandidat;
}

/// Mengelompokkan [model]: satu fungsi, diuji. Pemilihan model produksi lewat
/// [pilihModelProduksi].
KelompokModel kelompokkanModel(List<MlModelInfo> model) {
  ModelRingkas ringkas(MlModelInfo m) =>
      (version: m.version, aktif: m.isActive ?? false);
  final versi = pilihModelProduksi(model.map(ringkas));
  MlModelInfo? produksi;
  final lain = <MlModelInfo>[];
  final kandidat = <MlModelInfo>[];
  for (final m in model) {
    if (m.version == versi) {
      produksi = m;
    } else if (adalahKandidat(ringkas(m))) {
      kandidat.add(m);
    } else {
      lain.add(m);
    }
  }
  return KelompokModel(produksi: produksi, lainAktif: lain, kandidat: kandidat);
}

/// Model yang dikelompokkan.
final kelompokModelProvider = FutureProvider<KelompokModel>((ref) async {
  final model = await ref.watch(modelMlProvider.future);
  return kelompokkanModel(model);
});

/// Prediksi terbaru satu saham dari model produksi (urut tanggal menurun,
/// maks 30). Kosong bila model produksi tidak ditemukan atau belum ada baris.
final prediksiMlProvider =
    FutureProvider.family<List<MlPrediction>, String>((ref, kode) async {
  final kelompok = await ref.watch(kelompokModelProvider.future);
  final versi = kelompok.produksi?.version;
  if (versi == null) return const [];
  return ref
      .watch(mlRepositoryProvider)
      .prediksi(kode, batas: 30, modelVersion: versi);
}, retry: (_, _) => null);

/// Rekam jejak live model produksi, dari `ml_prediction` bersama semua saham
/// milik pengguna yang hasilnya sudah terisi.
final rekamJejakProvider = FutureProvider<RekamJejak>((ref) async {
  final kelompok = await ref.watch(kelompokModelProvider.future);
  final versi = kelompok.produksi?.version;
  if (versi == null) return const RekamJejak(selesai: 0, menang: 0);
  final baris = await ref.watch(mlRepositoryProvider).prediksiSelesai(versi);
  return hitungRekamJejak(baris.map((p) => p.outcomeWin));
}, retry: (_, _) => null);

/// Baris `market_signal` terbaru (IHSG). Boleh kosong.
final sinyalPasarProvider = FutureProvider<List<MarketSignal>>(
  (ref) => ref.watch(mlRepositoryProvider).sinyalPasar(batas: 1),
  retry: (_, _) => null,
);
