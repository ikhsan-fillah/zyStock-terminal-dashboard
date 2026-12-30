/// RK3 sampai RK5: rekap IHSG bulan dan tahun berjalan. Murni Dart.
library;

import '../format/format_tanggal.dart';
import '../format/perubahan.dart';

/// Tutup satu hari bursa.
typedef TutupHarian = ({DateTime tanggal, double tutup});

/// Segmen kartu Rekap.
enum RentangRekap {
  /// Bulan berjalan: satu gedung per hari.
  bulan,

  /// Tahun berjalan: satu gedung per bulan.
  tahun,
}

/// Satu gedung "kota malam".
class GedungRekap {
  /// Membuat gedung.
  const GedungRekap(this.tutup, this.arah);

  /// Harga tutup hari atau bulan itu.
  final double tutup;

  /// 1 naik, -1 turun, 0 tetap atau pembandingnya tidak ada.
  final int arah;
}

/// Angka kartu Rekap untuk satu rentang.
class RekapIhsg {
  /// Membuat rekap.
  const RekapIhsg({
    required this.persen,
    required this.naik,
    required this.turun,
    required this.tetap,
    required this.sampai,
    required this.gedung,
  });

  /// Perubahan rentang berjalan; null bila pembandingnya tidak ada (RK3).
  final double? persen;

  /// Jumlah hari (atau bulan) naik, turun, dan tetap.
  final int naik, turun, tetap;

  /// Tanggal data terakhir (RK4).
  final DateTime sampai;

  /// Gedung dari kiri ke kanan.
  final List<GedungRekap> gedung;
}

/// Perubahan dalam persen; null bila pembandingnya tidak ada atau nol.
double? _persen(double tutup, double? sebelum) =>
    sebelum == null || sebelum == 0 ? null : (tutup / sebelum - 1) * 100;

/// RK3 dan RK4. [bar] urut naik menurut tanggal; null bila kosong. Rentang
/// mengikuti tanggal data terakhir, bukan jam HP.
RekapIhsg? rekapIhsg(List<TutupHarian> bar, RentangRekap rentang) {
  if (bar.isEmpty) return null;
  final akhir = bar.last.tanggal;

  // Tutup terakhir tiap bulan kalender.
  final bulanan = <int, double>{
    for (final b in bar) b.tanggal.year * 12 + b.tanggal.month: b.tutup,
  };
  final kini = akhir.year * 12 + akhir.month;

  double? pembanding;
  final gedung = <GedungRekap>[];
  var naik = 0, turun = 0, tetap = 0;

  void tambah(double tutup, double? sebelum) {
    final p = bulatkanUntukTampil(_persen(tutup, sebelum), 2);
    final arah = p == null ? 0 : p.sign.toInt();
    if (p != null) {
      if (arah > 0) {
        naik++;
      } else if (arah < 0) {
        turun++;
      } else {
        tetap++;
      }
    }
    gedung.add(GedungRekap(tutup, arah));
  }

  if (rentang == RentangRekap.bulan) {
    pembanding = bulanan[kini - 1];
    for (var i = 0; i < bar.length; i++) {
      final t = bar[i].tanggal;
      if (t.year != akhir.year || t.month != akhir.month) continue;
      tambah(bar[i].tutup, i == 0 ? null : bar[i - 1].tutup);
    }
  } else {
    for (final b in bar) {
      if (b.tanggal.year == akhir.year - 1) pembanding = b.tutup;
    }
    for (var m = 1; m <= akhir.month; m++) {
      final kunci = akhir.year * 12 + m;
      final tutup = bulanan[kunci];
      if (tutup != null) tambah(tutup, bulanan[kunci - 1]);
    }
  }

  return RekapIhsg(
    persen: _persen(bar.last.tutup, pembanding),
    naik: naik,
    turun: turun,
    tetap: tetap,
    sampai: akhir,
    gedung: gedung,
  );
}

/// RK4: "8 hari naik, 9 hari turun, sampai 23 Des."
String kalimatRekap(RekapIhsg r, RentangRekap rentang) {
  final satuan = rentang == RentangRekap.bulan ? 'hari' : 'bulan';
  return [
    '${r.naik} $satuan naik',
    '${r.turun} $satuan turun',
    if (r.tetap > 0) '${r.tetap} $satuan tetap',
    'sampai ${r.sampai.day} ${namaBulanSingkat(r.sampai.month)}.',
  ].join(', ');
}

/// RK5: tinggi gedung untuk tutup [c] di antara [terendah] dan [tertinggi].
double tinggiGedung(double c, double terendah, double tertinggi) =>
    tertinggi == terendah
    ? 58
    : 21 + 75 * (c - terendah) / (tertinggi - terendah);

/// RK5: apakah jendela kolom [p] baris [q] pada gedung [n] menyala.
bool jendelaGedung(int n, int p, int q) => (n * 7 + p * 5 + q * 3) % 4 == 0;
