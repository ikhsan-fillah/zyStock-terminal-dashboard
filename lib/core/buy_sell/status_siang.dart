/// Status, umur, dan keadaan harga siang (SG6 sampai SG8). Murni Dart; waktu
/// sekarang selalu menjadi masukan.
library;

import '../../data/models/harga_siang.dart';
import '../status/freshness_status.dart';
import 'indikator_buy_sell.dart';

/// Menit WIB: istirahat (tidak dihitung) dan akhir sesi. USULAN (SG6, SG7).
const int _istirahatMulai = 12 * 60 + 16;
const int _istirahatSelesai = 13 * 60 + 40;
const int _sesiSelesai = 16 * 60 + 36;

/// SG6. Batas umur sebelum basi, dalam menit jadwal. USULAN.
const int _batasBasiMenit = 30;

DateTime _wib(DateTime t) => t.toUtc().add(const Duration(hours: 7));

int _menit(DateTime wib) => wib.hour * 60 + wib.minute;

/// Menit jadwal antara dua waktu di hari yang sama: istirahat tidak dihitung,
/// dan sesudah 16.36 tidak bertambah.
int _menitJadwal(DateTime dari, DateTime sampai) {
  int jadwal(DateTime t) {
    final w = _wib(t);
    var m = _menit(w);
    if (m > _sesiSelesai) m = _sesiSelesai;
    if (m >= _istirahatSelesai) {
      return m - (_istirahatSelesai - _istirahatMulai);
    }
    return m > _istirahatMulai ? _istirahatMulai : m;
  }

  final selisih = jadwal(sampai) - jadwal(dari);
  return selisih < 0 ? 0 : selisih;
}

/// SG6. Satu status untuk seluruh app. Saat baca gagal, pemanggil memberi
/// [putaran] terakhir yang berhasil dibaca, sehingga umurnya terus bertambah.
FreshnessStatus statusSiang({
  required bool tabelAda,
  required List<PutaranSiang> putaran,
  required DateTime sekarang,
}) {
  if (!tabelAda) return FreshnessStatus.dimatikan;
  final hari = kunciHari(_wib(sekarang));
  final olahan = [
    for (final p in putaran)
      if (p.diolah != null && kunciHari(_wib(p.dikirim)) == hari) p,
  ]..sort((a, b) => a.dikirim.compareTo(b.dikirim));
  if (!olahan.any((p) => (p.hariIni ?? 0) > 0)) return FreshnessStatus.kosong;
  final berhasil = olahan.lastWhere((p) => (p.berhasil ?? 0) > 0);
  if (_menitJadwal(berhasil.diolah!, sekarang) > _batasBasiMenit) {
    return FreshnessStatus.basi;
  }
  final akhir = olahan.last;
  if (akhir.diminta > 0 && (akhir.gagal ?? 0) / akhir.diminta > 0.1) {
    return FreshnessStatus.sebagian;
  }
  return FreshnessStatus.segar;
}

/// SG7. "telat 12 menit", "telat 2 jam 38 menit", atau "sesi selesai" (U).
String teksUmurHarga(DateTime waktuHarga, DateTime sekarang) {
  if (_menit(_wib(sekarang)) >= _sesiSelesai) return 'sesi selesai';
  var menit = sekarang.difference(waktuHarga).inMinutes;
  if (menit < 0) menit = 0;
  return menit < 60
      ? 'telat $menit menit'
      : 'telat ${menit ~/ 60} jam ${menit % 60} menit';
}

/// SG8.
enum JenisKeadaan { biasa, belumTransaksi, sepi, belumTerambil }

/// [jam] "HH.MM" WIB untuk [JenisKeadaan.sepi] dan
/// [JenisKeadaan.belumTerambil].
typedef KeadaanSaham = ({JenisKeadaan jenis, String? jam});

/// SG8. [pilihan]: saham itu ada di Watchlist (ikut putaran `watchlist`).
KeadaanSaham keadaanSaham({
  required String kode,
  required bool pilihan,
  required HargaSiang? harga,
  required List<PutaranSiang> putaran,
  required FreshnessStatus status,
  required DateTime sekarang,
}) {
  final hari = kunciHari(_wib(sekarang));
  if (harga == null || kunciHari(harga.tanggal) != hari) {
    return (jenis: JenisKeadaan.belumTransaksi, jam: null);
  }
  final w = _wib(harga.waktuHarga);
  final jam =
      '${w.hour.toString().padLeft(2, '0')}.'
      '${w.minute.toString().padLeft(2, '0')}';
  PutaranSiang? akhir;
  for (final p in putaran) {
    if (p.diolah == null || (p.lingkup == 'watchlist' && !pilihan)) continue;
    if (akhir == null || p.dikirim.isAfter(akhir.dikirim)) akhir = p;
  }
  if (akhir != null &&
      status == FreshnessStatus.sebagian &&
      harga.diambil.isBefore(akhir.dikirim)) {
    return (jenis: JenisKeadaan.belumTerambil, jam: jam);
  }
  // USULAN: "lebih tua dari 30 menit" dihitung dalam menit jadwal, supaya
  // istirahat tidak membuat semua saham tampak sepi.
  if (_menitJadwal(harga.waktuHarga, sekarang) > _batasBasiMenit &&
      !(akhir?.belum.contains(kode) ?? false)) {
    return (jenis: JenisKeadaan.sepi, jam: jam);
  }
  return (jenis: JenisKeadaan.biasa, jam: null);
}
