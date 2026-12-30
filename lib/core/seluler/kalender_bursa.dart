/// RK7 sampai RK10: kalender bursa IHSG, Senin sampai Jumat. Murni Dart.
library;

import '../berita/libur_bursa.dart';
import '../format/perubahan.dart';
import 'rekap_ihsg.dart';

/// Isi satu sel kalender.
enum JenisSel {
  /// Hari bursa yang ada barnya.
  bursa,

  /// Libur bursa menurut kalender.
  libur,

  /// Ditulis "-": belum ada bar, tanggal mendatang, atau tidak diketahui.
  kosong,
}

/// Satu hari kerja pada kalender.
class SelKalender {
  /// Membuat sel.
  const SelKalender({
    required this.tanggal,
    required this.jenis,
    required this.kolom,
    required this.baris,
    this.tutup,
    this.persen,
    this.poin,
    this.bolong = false,
  });

  /// Tanggal (UTC, hanya tanggalnya yang dipakai).
  final DateTime tanggal;

  /// Isi sel.
  final JenisSel jenis;

  /// 0 = Senin sampai 4 = Jumat.
  final int kolom;

  /// Baris minggu, mulai 0.
  final int baris;

  /// Harga tutup; null bila bukan hari bursa berbar.
  final double? tutup;

  /// Perubahan persen terhadap bar sebelumnya (dua angka); null = "-".
  final double? persen;

  /// Perubahan poin.
  final double? poin;

  /// Hari bursa tanpa bar padahal ada data sebelum dan sesudahnya (RK10).
  final bool bolong;
}

DateTime _hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// RK7. Sel hari kerja bulan [bulan] tahun [tahun] dari [bar] (urut naik).
List<SelKalender> selBulan(List<TutupHarian> bar, int tahun, int bulan) {
  final indeks = {for (final (i, b) in bar.indexed) _hari(b.tanggal): i};
  final pertama = bar.isEmpty ? null : _hari(bar.first.tanggal);
  final akhir = bar.isEmpty ? null : _hari(bar.last.tanggal);

  final sel = <SelKalender>[];
  DateTime? senin;
  final jumlahHari = DateTime.utc(tahun, bulan + 1, 0).day;
  for (var d = 1; d <= jumlahHari; d++) {
    final t = DateTime.utc(tahun, bulan, d);
    if (t.weekday > DateTime.friday) continue;
    senin ??= t.subtract(Duration(days: t.weekday - 1));
    final kolom = t.weekday - 1;
    final baris = t.difference(senin).inDays ~/ 7;

    final i = indeks[t];
    if (i != null) {
      final c = bar[i].tutup;
      final sebelum = i == 0 ? null : bar[i - 1].tutup;
      final ada = sebelum != null && sebelum != 0;
      sel.add(
        SelKalender(
          tanggal: t,
          jenis: JenisSel.bursa,
          kolom: kolom,
          baris: baris,
          tutup: c,
          persen: ada
              ? bulatkanUntukTampil((c / sebelum - 1) * 100, 2)
              : null,
          poin: ada ? c - sebelum : null,
        ),
      );
      continue;
    }

    final libur = liburBursa(t);
    sel.add(
      SelKalender(
        tanggal: t,
        jenis: libur ? JenisSel.libur : JenisSel.kosong,
        kolom: kolom,
        baris: baris,
        // Kalender tahun itu belum ada: tidak ditebak (RK7).
        bolong:
            !libur &&
            kalenderLiburTersedia(t) &&
            pertama != null &&
            !t.isBefore(pertama) &&
            !t.isAfter(akhir!),
      ),
    );
  }
  return sel;
}

/// RK10: ada hari bursa tanpa bar.
bool adaBolong(List<SelKalender> sel) => sel.any((s) => s.bolong);

/// RK9 (U): Januari tahun data terakhir sampai bulan data terakhir.
List<(int, int)> bulanKalender(List<TutupHarian> bar) {
  if (bar.isEmpty) return const [];
  final akhir = bar.last.tanggal;
  return [for (var b = 1; b <= akhir.month; b++) (akhir.year, b)];
}

/// RK8 (U): 0 sampai 8 (4 = tetap), memakai 9 warna Peta panas dengan ambang
/// 0,4, 0,8, dan 1,5. Null bila [persen] tidak ada.
int? tingkatKalender(double? persen) {
  final p = bulatkanUntukTampil(persen, 2);
  if (p == null) return null;
  if (p == 0) return 4;
  final a = p.abs();
  final n = a < 0.4
      ? 1
      : a < 0.8
      ? 2
      : a < 1.5
      ? 3
      : 4;
  return p > 0 ? 4 + n : 4 - n;
}
