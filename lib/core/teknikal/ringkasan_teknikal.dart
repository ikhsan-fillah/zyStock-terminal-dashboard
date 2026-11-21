/// Ringkasan teknikal satu saham, dihitung sepenuhnya dari harga harian.
/// Murni Dart. Memakai fungsi indikator P3 apa adanya; tidak menyesuaikan
/// harga (aksi korporasi hanya DITANDAI, lihat [cariLonjakanHarga]).
///
/// Aturan data kosong: indikator yang barnya belum cukup (atau hasilnya null)
/// bernilai null, tidak pernah 0 atau angka pengisi. Tampilan menulisnya "-".
library;

import '../format/perubahan.dart';
import '../indikator/indikator.dart';

/// Jumlah bar minimum tiap indikator (dari definisi fungsi P3).
abstract final class ButuhBar {
  /// SMA 20, Bollinger 20, support/resist 20, volume vs rata-rata 20.
  static const int n20 = 20;

  /// SMA 50.
  static const int ma50 = 50;

  /// RSI Wilder 14 butuh 14 selisih, jadi 15 bar.
  static const int rsi = 15;

  /// MACD 12/26/9: garis mulai di bar ke-26, sinyal di bar ke-34.
  static const int macd = 34;

  /// ATR Wilder 14 butuh 14 true range, jadi 15 bar.
  static const int atr = 15;
}

/// Zona RSI. Dipakai bersama kata "jenuh beli"/"jenuh jual" selain warna.
enum ZonaRsi {
  /// RSI di atas 70.
  jenuhBeli('jenuh beli'),

  /// RSI 30 sampai 70.
  netral('netral'),

  /// RSI di bawah 30.
  jenuhJual('jenuh jual'),

  /// RSI belum bisa dihitung.
  kosong('-');

  const ZonaRsi(this.kata);

  /// Kata untuk tampilan dan pembaca layar.
  final String kata;
}

/// Zona dari [rsi]. Batas dibandingkan pada angka yang TAMPIL (1 desimal):
/// 70,04 tampil "70,0" dan tetap netral, supaya kata tidak bertentangan
/// dengan angka di layar.
ZonaRsi zonaRsi(double? rsi) {
  final tampil = bulatkanUntukTampil(rsi, 1);
  if (tampil == null) return ZonaRsi.kosong;
  if (tampil > 70) return ZonaRsi.jenuhBeli;
  if (tampil < 30) return ZonaRsi.jenuhJual;
  return ZonaRsi.netral;
}

/// Loncatan tutup antardua bar berurutan yang melewati ambang.
typedef LonjakanHarga = ({int indeks, double persen});

/// Ambang aksi korporasi: perubahan lebih dari 40% antardua bar berurutan.
/// USULAN (Q12), belum diputuskan Ikhsan. Saham IDX dibatasi auto-rejection
/// kira-kira 35% per hari, jadi loncatan lebih besar hampir pasti split,
/// reverse split, atau data yang belum disesuaikan.
const double ambangAksiKorporasi = 0.4;

/// Jendela bar terakhir yang diperiksa untuk aksi korporasi. USULAN (Q12):
/// satu tahun bursa, supaya split lama tidak menandai saham selamanya.
const int jendelaAksiKorporasi = 250;

/// Loncatan tutup TERBARU yang melewati [ambang] dalam [jendela] bar terakhir
/// [tutup], atau null bila tidak ada. `indeks` menunjuk bar SETELAH loncatan
/// (indeks di [tutup]). Tidak menyesuaikan harga; hanya menandai.
LonjakanHarga? cariLonjakanHarga(
  List<double> tutup, {
  double ambang = ambangAksiKorporasi,
  int jendela = jendelaAksiKorporasi,
}) {
  final mulai = tutup.length > jendela ? tutup.length - jendela : 0;
  for (var i = tutup.length - 1; i > mulai; i--) {
    final sebelumnya = tutup[i - 1];
    if (sebelumnya == 0) continue;
    final persen = (tutup[i] - sebelumnya) / sebelumnya;
    if (persen.abs() > ambang) return (indeks: i, persen: persen * 100);
  }
  return null;
}

/// Hasil ringkasan teknikal bar terakhir. Semua nilai bisa null.
class RingkasanTeknikal {
  /// Membuat ringkasan.
  const RingkasanTeknikal({
    required this.jumlahBar,
    this.tutup,
    this.ma20,
    this.ma50,
    this.rsi14,
    this.macdGaris,
    this.macdSinyal,
    this.macdHistogram,
    this.atr14,
    this.volumeRasio,
    this.support20,
    this.resist20,
    this.persenB,
  });

  /// Jumlah bar (OHLC lengkap) yang dipakai.
  final int jumlahBar;

  /// Tutup bar terakhir.
  final double? tutup;

  /// SMA 20 di bar terakhir.
  final double? ma20;

  /// SMA 50 di bar terakhir.
  final double? ma50;

  /// RSI 14 (Wilder) di bar terakhir.
  final double? rsi14;

  /// Garis MACD 12/26.
  final double? macdGaris;

  /// Sinyal MACD (EMA 9).
  final double? macdSinyal;

  /// Histogram MACD (garis dikurangi sinyal).
  final double? macdHistogram;

  /// ATR Wilder 14.
  final double? atr14;

  /// Volume bar terakhir dibagi rata-rata 20 bar (termasuk bar terakhir,
  /// USULAN). Null bila volume ada yang kosong di 20 bar terakhir.
  final double? volumeRasio;

  /// Terendah 20 bar terakhir.
  final double? support20;

  /// Tertinggi 20 bar terakhir.
  final double? resist20;

  /// Bollinger %B: posisi tutup di antara pita bawah (0) dan atas (1).
  final double? persenB;

  /// Selisih persen tutup terhadap MA20, null bila salah satunya kosong.
  double? get tutupVsMa20Persen => _persen(tutup, ma20);

  /// Selisih persen MA20 terhadap MA50, null bila salah satunya kosong.
  double? get ma20VsMa50Persen => _persen(ma20, ma50);

  /// ATR sebagai persen dari tutup, null bila salah satunya kosong.
  double? get atrPersen =>
      (atr14 == null || tutup == null || tutup == 0) ? null : atr14! / tutup! * 100;

  /// Zona RSI.
  ZonaRsi get zona => zonaRsi(rsi14);

  static double? _persen(double? nilai, double? acuan) =>
      (nilai == null || acuan == null || acuan == 0)
          ? null
          : (nilai - acuan) / acuan * 100;
}

/// Menghitung [RingkasanTeknikal] dari deret sejajar (terlama dulu). Bar yang
/// OHLC-nya tidak lengkap harus sudah dibuang pemanggil. [volume] dalam
/// LEMBAR, sudah lewat [volumeBermakna]; elemen null berarti tidak ada data.
RingkasanTeknikal hitungTeknikal({
  required List<double> tutup,
  required List<double> tinggi,
  required List<double> rendah,
  required List<int?> volume,
}) {
  final n = tutup.length;
  if (tinggi.length != n || rendah.length != n || volume.length != n) {
    throw ArgumentError('tutup, tinggi, rendah, volume harus sama panjang');
  }
  if (n == 0) return const RingkasanTeknikal(jumlahBar: 0);

  final m = macd(tutup);
  final bb = bollinger(tutup);
  final sr = supportResist(rendah, tinggi);
  final atr = atrWilder(tinggi, rendah, tutup);

  double? persenB;
  final atas = bb.atas[n - 1];
  final bawah = bb.bawah[n - 1];
  if (atas != null && bawah != null && atas > bawah) {
    persenB = (tutup[n - 1] - bawah) / (atas - bawah);
  }

  return RingkasanTeknikal(
    jumlahBar: n,
    tutup: tutup[n - 1],
    ma20: sma(tutup, 20)[n - 1],
    ma50: sma(tutup, 50)[n - 1],
    rsi14: rsiWilder(tutup)[n - 1],
    macdGaris: m.garis[n - 1],
    macdSinyal: m.sinyal[n - 1],
    macdHistogram: m.histogram[n - 1],
    atr14: atr[n - 1],
    volumeRasio: _volumeRasio(volume),
    support20: sr.support,
    resist20: sr.resist,
    persenB: persenB,
  );
}

double? _volumeRasio(List<int?> volume) {
  if (volume.length < ButuhBar.n20) return null;
  final ekor = volume.sublist(volume.length - ButuhBar.n20);
  if (ekor.any((v) => v == null)) return null;
  return volumeVsRataRata([for (final v in ekor) v!.toDouble()]).last;
}
