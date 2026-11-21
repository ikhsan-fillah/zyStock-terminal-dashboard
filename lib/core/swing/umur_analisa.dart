/// Umur sebuah analisa swing: berapa hari bursa lewat dan berapa harga
/// bergerak sejak analisa. Murni Dart.
library;

import '../format/format_angka.dart';

/// Bar yang dibutuhkan: tanggal dan harga tutup.
typedef TutupHarian = ({DateTime tanggal, double close});

/// Umur analisa.
class UmurAnalisa {
  /// Membuat umur.
  const UmurAnalisa({required this.hariBursa, required this.persenGerak});

  /// Jumlah hari bursa (tanggal bar harga) sesudah tanggal analisa.
  final int hariBursa;

  /// Perubahan harga tutup terbaru terhadap tutup pada tanggal analisa,
  /// dalam persen (1,5 berarti +1,5%).
  final double persenGerak;
}

DateTime _hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// Menghitung umur analisa bertanggal [tanggalAnalisa] dari [bar] (terlama
/// dulu). Hari bursa dihitung dari bar harga, bukan kalender, jadi libur bursa
/// tidak terhitung. Null bila tidak ada bar pada atau sebelum tanggal analisa
/// (harga acuan tidak diketahui; tidak menebak) atau tutupnya tidak positif.
UmurAnalisa? hitungUmurAnalisa({
  required DateTime tanggalAnalisa,
  required List<TutupHarian> bar,
}) {
  final batas = _hari(tanggalAnalisa);
  TutupHarian? acuan;
  final sesudah = <DateTime>{};
  for (final b in bar) {
    final h = _hari(b.tanggal);
    if (h.isAfter(batas)) {
      sesudah.add(h);
    } else {
      acuan = b;
    }
  }
  if (acuan == null || acuan.close <= 0 || !acuan.close.isFinite) return null;
  final terbaru = bar.last.close;
  if (!terbaru.isFinite) return null;
  return UmurAnalisa(
    hariBursa: sesudah.length,
    persenGerak: (terbaru / acuan.close - 1) * 100,
  );
}

/// Peringatan umur analisa, atau null bila umurnya tidak diketahui atau belum
/// ada hari bursa sejak analisa (dibuat pada penutupan terakhir). Memuat angka
/// nyata, bukan teks tetap. Ambang "mulai 1 hari bursa" adalah USULAN.
String? pesanUmurAnalisa(UmurAnalisa? umur) {
  if (umur == null || umur.hariBursa < 1) return null;
  return 'Harga bergerak ${formatPersen(umur.persenGerak, 1)} sejak analisa '
      '(${umur.hariBursa} hari bursa). Cek ulang level sebelum memakainya.';
}
