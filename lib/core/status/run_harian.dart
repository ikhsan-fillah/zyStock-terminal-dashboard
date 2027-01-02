/// Keadaan run harian `market-ml` dari tabel `run_log` untuk satu hari bursa.
/// Murni Dart, tanpa jam komputer: waktu dan hari bursa acuan selalu menjadi
/// masukan. USULAN sampai Ikhsan menyetujui (aturan m).
///
/// Dasar fakta (dibaca baca-saja oleh koordinator, 2 Jan 2027): run harian
/// hanya menulis satu baris di AKHIR run, dengan status `selesai` atau
/// `sebagian` dan note diawali [awalanRunHarian]. Run yang mati di tengah
/// tidak meninggalkan baris. Karena itu tidak adanya baris untuk hari bursa
/// acuan dibaca sebagai [KeadaanRunHarian.gagal]. Baris lain di tabel yang
/// sama (run broker manual) disaring lewat note.
library;

import '../berita/hari_bursa.dart';

/// Awalan note baris run harian `market-ml`.
const String awalanRunHarian = 'market-ml daily';

/// Keadaan run harian untuk satu hari bursa acuan.
enum KeadaanRunHarian {
  /// Run hari itu selesai dan mencatat hasilnya.
  selesai,

  /// Run hari itu selesai tetapi sebagian saham gagal ditulis.
  sebagian,

  /// Tidak ada baris run harian untuk hari bursa acuan: run tidak selesai
  /// atau tidak berjalan.
  gagal,

  /// Tidak bisa dipastikan: tabel belum terbaca, atau status run belum
  /// final (mis. `berjalan`) atau tidak dikenal. Tidak ditebak (aturan j).
  tidakDiketahui,
}

/// Satu baris `run_log` yang dipakai. Hanya kolom yang tercatat di
/// `docs/kontrak-data.md`.
class RunHarian {
  /// Membuat baris run.
  const RunHarian({required this.mulai, required this.status, this.note});

  /// Waktu mulai run (`started_at`), instan.
  final DateTime mulai;

  /// Status mentah (`status`): `selesai` | `sebagian` | `berjalan` | lainnya.
  final String status;

  /// Catatan run (`note`), null bila kosong.
  final String? note;

  /// Apakah baris ini run harian `market-ml` (bukan run broker manual).
  bool get adalahRunHarian =>
      (note ?? '').trimLeft().startsWith(awalanRunHarian);
}

/// Keadaan run harian untuk [hariBursaAcuan] (tanggal UTC tanpa jam, hari
/// bursa yang seharusnya sudah punya data; lihat `hariBursaSeharusnya`).
///
/// [runs] null berarti tabel belum terbaca: hasilnya [KeadaanRunHarian.tidakDiketahui],
/// bukan gagal, karena kegagalan membaca bukan bukti run gagal.
KeadaanRunHarian keadaanRunHarian({
  required List<RunHarian>? runs,
  required DateTime hariBursaAcuan,
}) {
  if (runs == null) return KeadaanRunHarian.tidakDiketahui;
  final acuan = DateTime.utc(
    hariBursaAcuan.year,
    hariBursaAcuan.month,
    hariBursaAcuan.day,
  );
  final hari = [
    for (final r in runs)
      if (r.adalahRunHarian && tanggalWib(r.mulai) == acuan) r,
  ]..sort((a, b) => b.mulai.compareTo(a.mulai));
  if (hari.isEmpty) return KeadaanRunHarian.gagal;
  return switch (hari.first.status) {
    'selesai' => KeadaanRunHarian.selesai,
    'sebagian' => KeadaanRunHarian.sebagian,
    _ => KeadaanRunHarian.tidakDiketahui,
  };
}
