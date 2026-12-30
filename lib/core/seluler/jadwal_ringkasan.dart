/// Aturan waktu ringkasan malam (K9). Murni Dart, selalu WIB.
library;

import '../berita/hari_bursa.dart';
import '../berita/libur_bursa.dart';

/// Pemeriksaan mulai 21.45 WIB: server menghitung sinyal 21.05 dan status
/// swing 21.30 WIB. Satuan: menit sejak tengah malam WIB.
const int menitMulaiPeriksa = 21 * 60 + 45;

/// JR1: jam yang bisa dipilih, dalam menit (rentangnya USULAN).
final List<int> pilihanJamRingkasan = [
  for (var m = menitMulaiPeriksa; m <= 23 * 60 + 30; m += 15) m,
];

/// "21.45".
String teksJam(int menit) =>
    '${menit ~/ 60}.${(menit % 60).toString().padLeft(2, '0')}';

/// Menit dari teks tersimpan; yang tidak sah dibaca sebagai 21.45 (JR1).
int menitDariTeks(Object? teks) => pilihanJamRingkasan.firstWhere(
  (m) => teksJam(m) == teks,
  orElse: () => menitMulaiPeriksa,
);

/// JR2: jam pilihan + 30 menit, paling lambat 23.59 (USULAN).
int menitBatas(int menitMulai) =>
    menitMulai + 30 > 23 * 60 + 59 ? 23 * 60 + 59 : menitMulai + 30;

/// JR3: sampai jam ini pilihan malam yang larut masih disusulkan.
const int _menitAkhirSusulan = 3 * 60;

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

  /// Sudah lewat batas tunggu (bawaan 22.15 WIB).
  final bool lewatBatasTunggu;

  /// Null berarti ringkasan boleh disusun.
  final AlasanLewati? lewati;

  /// Apakah ringkasan boleh disusun sekarang.
  bool get jalan => lewati == null;
}

/// Memeriksa apakah [sekarang] (instan apa pun zonanya) waktunya menyusun
/// ringkasan. [terakhirDikirim] adalah tanggal bursa ringkasan terakhir
/// (satu ringkasan per tanggal).
JadwalRingkasan periksaJadwal(
  DateTime sekarang, {
  DateTime? terakhirDikirim,
  int menitMulai = menitMulaiPeriksa,
}) {
  final wib = sekarang.toUtc().add(const Duration(hours: 7));
  final tanggal = tanggalWib(sekarang);
  final menit = wib.hour * 60 + wib.minute;
  bool terkirim(DateTime t) =>
      terakhirDikirim != null &&
      terakhirDikirim.year == t.year &&
      terakhirDikirim.month == t.month &&
      terakhirDikirim.day == t.day;

  // JR3 (USULAN): pemeriksaan 15 menitan bisa baru jalan sesudah 00.00.
  if (menit < _menitAkhirSusulan && menitMulai >= 23 * 60) {
    final kemarin = tanggal.subtract(const Duration(days: 1));
    if (kalenderLiburTersedia(kemarin) &&
        hariKerja(kemarin) &&
        !terkirim(kemarin)) {
      return JadwalRingkasan(tanggal: kemarin, lewatBatasTunggu: true);
    }
  }

  AlasanLewati? lewati;
  if (!kalenderLiburTersedia(tanggal)) {
    lewati = AlasanLewati.kalenderBelumAda;
  } else if (!hariKerja(tanggal)) {
    lewati = AlasanLewati.bukanHariBursa;
  } else if (menit < menitMulai) {
    lewati = AlasanLewati.belumWaktunya;
  } else if (terkirim(tanggal)) {
    lewati = AlasanLewati.sudahDikirim;
  }
  return JadwalRingkasan(
    tanggal: tanggal,
    lewatBatasTunggu: menit >= menitBatas(menitMulai),
    lewati: lewati,
  );
}
