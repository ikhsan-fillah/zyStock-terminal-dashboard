import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/indikator/gap_harga.dart';
import '../../../core/indikator/indikator.dart';
import '../../../data/models/price_bar.dart';
import '../../../data/repositories/providers.dart';

/// Jumlah bar yang dimuat untuk chart (cukup untuk 5 tahun bursa). Berbeda
/// dengan `jumlahBarUtama` (120) yang hanya untuk judul dan baris watchlist.
const int jumlahBarChart = 1300;

/// Bar dan semua indikator untuk satu saham, dihitung SEKALI di seluruh bar.
/// Ganti rentang hanya memotong jendela gambar, tidak menghitung ulang, jadi
/// MA50 dan MACD benar juga di tepi kiri jendela.
///
/// Bar yang OHLC-nya tidak lengkap dibuang (tidak diisi angka pengganti).
/// Semua deret indikator sejajar dengan [bar]; nilai null berarti belum cukup
/// riwayat dan tidak digambar.
class DataChart {
  const DataChart._({
    required this.kode,
    required this.bar,
    required this.ma20,
    required this.ma50,
    required this.rsi14,
    required this.stochK,
    required this.stochD,
    required this.macdGaris,
    required this.macdSinyal,
    required this.macdHistogram,
    required this.bollingerTengah,
    required this.bollingerAtas,
    required this.bollingerBawah,
    required this.gap,
    required this.adaHariIni,
  });

  /// Menghitung dari [semua] bar (terlama dulu) milik [kode].
  factory DataChart.dari(
    String kode,
    List<PriceBar> semua, {
    bool adaHariIni = false,
  }) {
    final bar = [
      for (final b in semua)
        if (b.lengkap) b,
    ];
    final tutup = [for (final b in bar) b.close!];
    final m = macd(tutup);
    final st = stochRsi(tutup);
    final bb = bollinger(tutup);
    // Gap hanya dari bar yang sudah tutup (keputusan 29 Des).
    final tutupan = adaHariIni ? bar.sublist(0, bar.length - 1) : bar;
    return DataChart._(
      kode: kode,
      bar: bar,
      ma20: sma(tutup, 20),
      ma50: sma(tutup, 50),
      rsi14: rsiWilder(tutup),
      stochK: st.k,
      stochD: st.d,
      macdGaris: m.garis,
      macdSinyal: m.sinyal,
      macdHistogram: m.histogram,
      bollingerTengah: bb.tengah,
      bollingerAtas: bb.atas,
      bollingerBawah: bb.bawah,
      gap: cariGapHarga(
        tanggal: [for (final b in tutupan) b.tradeDate],
        buka: [for (final b in tutupan) b.open!],
        tinggi: [for (final b in tutupan) b.high!],
        rendah: [for (final b in tutupan) b.low!],
        tutup: [for (final b in tutupan) b.close!],
      ),
      adaHariIni: adaHariIni,
    );
  }

  /// Kode saham atau `^JKSE`.
  final String kode;

  /// Bar dengan OHLC lengkap, terlama dulu.
  final List<PriceBar> bar;

  /// SMA 20 atas tutup.
  final List<double?> ma20;

  /// SMA 50 atas tutup.
  final List<double?> ma50;

  /// RSI 14 (Wilder).
  final List<double?> rsi14;

  /// Stoch RSI %K (14, 14, 3, 3), skala 0 sampai 100. Dipakai area "RSI" chart.
  final List<double?> stochK;

  /// Stoch RSI %D (SMA 3 dari %K).
  final List<double?> stochD;

  /// Garis MACD 12/26.
  final List<double?> macdGaris;

  /// Sinyal MACD (EMA 9).
  final List<double?> macdSinyal;

  /// Histogram MACD.
  final List<double?> macdHistogram;

  /// Bollinger 20, 2: garis tengah.
  final List<double?> bollingerTengah;

  /// Bollinger: pita atas.
  final List<double?> bollingerAtas;

  /// Bollinger: pita bawah.
  final List<double?> bollingerBawah;

  /// Gap harga yang belum tertutup di seluruh bar (v3b), terlama dulu. Dihitung
  /// sekali bersama indikator lain.
  final List<GapHarga> gap;

  /// SG10. Bar terakhir adalah hari ini yang belum tutup.
  final bool adaHariIni;

  /// Jumlah bar.
  int get jumlah => bar.length;

  /// Jumlah bar yang sudah tutup.
  int get jumlahTutup => adaHariIni ? jumlah - 1 : jumlah;

  /// Apakah tidak ada bar sama sekali.
  bool get kosong => bar.isEmpty;

  /// Perubahan persen tutup bar ke-[indeks] terhadap bar sebelumnya, null
  /// bila bar pertama atau sebelumnya nol.
  double? perubahanPersen(int indeks) {
    if (indeks <= 0 || indeks >= bar.length) return null;
    final sebelumnya = bar[indeks - 1].close!;
    if (sebelumnya == 0) return null;
    return (bar[indeks].close! - sebelumnya) / sebelumnya * 100;
  }
}

/// Semua bar satu saham (sampai [jumlahBarChart]) beserta indikatornya.
/// Tanpa pengulangan otomatis: galat ditampilkan dengan tombol coba lagi.
final dataChartProvider = FutureProvider.family<DataChart, String>((
  ref,
  kode,
) async {
  final bar = await ref
      .watch(hargaRepositoryProvider)
      .bar(kode, jumlah: jumlahBarChart);
  return DataChart.dari(kode, bar);
}, retry: (_, _) => null);
