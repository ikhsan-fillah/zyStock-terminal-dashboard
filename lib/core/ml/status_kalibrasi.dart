/// Status panel kalibrasi skor ML (aturan e: segar, sebagian, basi, kosong,
/// dimatikan). Murni Dart.
///
/// Urutan: dimatikan, kosong, basi, sebagian, segar. USULAN (belum diputuskan
/// Ikhsan), sama dengan urutan panel fundamental dan broker.
library;

import '../status/freshness_status.dart';

/// USULAN: hasil nyata terbaru boleh tertinggal sampai sekian hari kalender
/// dari `ref_date` harga sebelum panel disebut basi. Hasil nyata terisi tiap
/// hari bursa saat prediksi berumur 10 hari bursa, jadi akhir pekan dan satu
/// hari libur tidak boleh membuatnya basi.
const int batasHariBasiKalibrasi = 4;

/// Status panel kalibrasi.
///
/// - [modelDimatikan]: tidak ada model produksi aktif, tetapi ada model
///   berawalan produksi yang `is_active = false` dan bukan kandidat (USULAN
///   arti "dimatikan" untuk panel ini).
/// - [adaModel]: model produksi aktif ditemukan.
/// - [dipakai]: jumlah baris yang masuk hitungan; 0 berarti kosong.
/// - [tidakDipakai]: baris selesai yang dibuang (skor atau hasil null).
/// - [sampelKecil]: [dipakai] di bawah ambang sampel kecil.
/// - [hasilTerbaru] dan [refDate]: bila salah satunya null, kebasian tidak
///   dinilai (tidak menebak).
FreshnessStatus statusKalibrasi({
  required bool modelDimatikan,
  required bool adaModel,
  required int dipakai,
  required int tidakDipakai,
  required bool sampelKecil,
  DateTime? hasilTerbaru,
  DateTime? refDate,
}) {
  if (!adaModel && modelDimatikan) return FreshnessStatus.dimatikan;
  if (!adaModel || dipakai == 0) return FreshnessStatus.kosong;
  if (hasilTerbaru != null && refDate != null) {
    final h = DateTime.utc(hasilTerbaru.year, hasilTerbaru.month, hasilTerbaru.day);
    final r = DateTime.utc(refDate.year, refDate.month, refDate.day);
    if (r.difference(h).inDays > batasHariBasiKalibrasi) {
      return FreshnessStatus.basi;
    }
  }
  if (sampelKecil || tidakDipakai > 0) return FreshnessStatus.sebagian;
  return FreshnessStatus.segar;
}
