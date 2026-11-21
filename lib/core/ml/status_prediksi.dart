/// Status kesegaran prediksi ML. Murni Dart.
library;

import '../status/freshness_status.dart';

/// Status panel ML dari tanggal prediksi terbaru dan `ref_date` harga:
/// - tidak ada prediksi: [FreshnessStatus.kosong];
/// - tanggal prediksi tertinggal dari [refDate]: [FreshnessStatus.basi];
/// - sama (atau lebih baru): [FreshnessStatus.segar];
/// - [refDate] belum diketahui: null (tidak menebak).
/// Hanya tanggal kalender yang dibandingkan.
FreshnessStatus? statusPrediksi({
  required DateTime? tanggalPrediksi,
  required DateTime? refDate,
}) {
  if (tanggalPrediksi == null) return FreshnessStatus.kosong;
  if (refDate == null) return null;
  final p = DateTime.utc(
    tanggalPrediksi.year,
    tanggalPrediksi.month,
    tanggalPrediksi.day,
  );
  final r = DateTime.utc(refDate.year, refDate.month, refDate.day);
  return p.isBefore(r) ? FreshnessStatus.basi : FreshnessStatus.segar;
}
