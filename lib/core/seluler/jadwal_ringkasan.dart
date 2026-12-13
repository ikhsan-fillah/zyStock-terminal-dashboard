/// Aturan waktu ringkasan malam (K9). Murni Dart, selalu WIB.
library;

import '../berita/hari_bursa.dart';
import '../berita/libur_bursa.dart';

/// Pemeriksaan mulai 21.45 WIB: server menghitung sinyal 21.05 dan status
/// swing 21.30 WIB. Satuan: menit sejak tengah malam WIB.
const int menitMulaiPeriksa = 21 * 60 + 45;

/// Sejak 22.15 WIB ringkasan dikirim walau data hari itu belum lengkap.
const int menitBatasTunggu = 22 * 60 + 15;

/// Mengapa pemeriksaan tidak dilanjutkan.
enum AlasanLewati {
  /// Kalender libur tahun itu belum diisi: diam, tidak menebak.
  kalenderBelumAda,

  /// Sabtu, Minggu, atau libur bursa.
  bukanHariBursa,

  /// Sebelum 21.45 WIB.
  belumWaktunya,

  /// Ringkasan tanggal bursa itu sudah dibuat.
  sudahDikirim,
}

/// Hasil pemeriksaan waktu.
class JadwalRingkasan {
  /// Membuat hasil.
  const JadwalRingkasan({
    required this.tanggal,
    required this.lewatBatasTunggu,
    this.lewati,
  });

  /// Tanggal kalender WIB saat diperiksa (tanggal UTC tanpa jam).
  final DateTime tanggal;

  /// Sudah 22.15 WIB atau lebih.
  final bool lewatBatasTunggu;

  /// Null berarti ringkasan boleh disusun.
  final AlasanLewati? lewati;

  /// Apakah ringkasan boleh disusun sekarang.
  bool get jalan => lewati == null;
}

/// Memeriksa apakah [sekarang] (instan apa pun zonanya) waktunya menyusun
/// ringkasan. [terakhirDikirim] adalah tanggal bursa ringkasan terakhir
/// (satu ringkasan per tanggal).
JadwalRingkasan periksaJadwal(DateTime sekarang, {DateTime? terakhirDikirim}) {
  final wib = sekarang.toUtc().add(const Duration(hours: 7));
  final tanggal = tanggalWib(sekarang);
  final menit = wib.hour * 60 + wib.minute;

  AlasanLewati? lewati;
  if (!kalenderLiburTersedia(tanggal)) {
    lewati = AlasanLewati.kalenderBelumAda;
  } else if (!hariKerja(tanggal)) {
    lewati = AlasanLewati.bukanHariBursa;
  } else if (menit < menitMulaiPeriksa) {
    lewati = AlasanLewati.belumWaktunya;
  } else if (terakhirDikirim != null &&
      terakhirDikirim.year == tanggal.year &&
      terakhirDikirim.month == tanggal.month &&
      terakhirDikirim.day == tanggal.day) {
    lewati = AlasanLewati.sudahDikirim;
  }
  return JadwalRingkasan(
    tanggal: tanggal,
    lewatBatasTunggu: menit >= menitBatasTunggu,
    lewati: lewati,
  );
}
